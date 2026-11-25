import CoreGraphics
import FeatureCore
import Foundation
import GafferCapture
import GafferDomain
import OSLog
import Observation
import SwiftUI

public struct CameraContext {
    public var mains: any MainsResolving
    public var batteryLevel: @MainActor () -> Int?
    public var sleep: @Sendable (Duration) async throws -> Void
    public var now: @Sendable () -> Date
    public var deviceName: String
    public var takeActivity: TakeActivity?

    @MainActor
    public init(
        mains: any MainsResolving = TimeZoneMains(),
        batteryLevel: @escaping @MainActor () -> Int? = { nil },
        sleep: @escaping @Sendable (Duration) async throws -> Void = {
            try await Task.sleep(for: $0)
        },
        now: @escaping @Sendable () -> Date = { Date() },
        deviceName: String = "iPhone",
        takeActivity: TakeActivity? = nil
    ) {
        self.mains = mains
        self.batteryLevel = batteryLevel
        self.sleep = sleep
        self.now = now
        self.deviceName = deviceName
        self.takeActivity = takeActivity
    }
}

@MainActor @Observable
public final class CameraModel {
    public static let overdueDelay = Duration.seconds(1)
    public static let biasRange: ClosedRange<Float> = -1...1
    public static let biasStep: Float = 1.0 / 3.0

    public internal(set) var phase: CameraPhase = .reading {
        didSet { context.takeActivity?.update(isRecording: phase == .recording) }
    }
    public internal(set) var reading: MeterReading = .empty
    public internal(set) var notice: PreflightNotice?
    public internal(set) var lens: Lens = .mm24
    public internal(set) var exposureBias: Float = 0
    public internal(set) var exposurePoint: CGPoint?
    public internal(set) var lastTake: LastTake?
    public internal(set) var hotAcknowledged = false
    public internal(set) var recordOnIPhoneAccepted = false
    public internal(set) var pendingGuide: PermissionGuide?
    public internal(set) var isOverdue = false
    public internal(set) var permissions = CameraPermissions(
        camera: .notDetermined, microphone: false, externalStorage: false)
    public internal(set) var capabilities: CameraCapabilities?
    public internal(set) var thermal: ThermalLevel = .nominal
    public internal(set) var audioSignal: Bool?
    public internal(set) var ssdConnected = false
    public internal(set) var ssdStorage: StorageStatus?
    public internal(set) var iPhoneStorage: StorageStatus?
    public internal(set) var storageChecked = false
    public internal(set) var resolvedMains: MainsResolution?
    public internal(set) var settingsRequests = 0
    public var previewedTake: URL?

    var activeTake: ActiveTake?
    var eventNotice: PreflightNotice?
    var stoppedForSpace = false
    var noSpaceTapped = false
    var microphoneAsked = false
    var ssdIdentity: String?
    var lastName: TakeName?
    var lastDrive: String?
    var preparedProfile: RecordingProfile?
    var preparedMains: MainsFrequency?
    var pendingSidecars: [(sidecar: TakeSidecar, movieURL: URL)] = []

    @ObservationIgnored let engine: any CameraEngine
    @ObservationIgnored let settings: CaptureSettings
    @ObservationIgnored let context: CameraContext
    @ObservationIgnored private var listeners: [Task<Void, Never>] = []
    @ObservationIgnored private var overdueTimer: Task<Void, Never>?
    @ObservationIgnored private var hasStarted = false

    static let logger = Logger(subsystem: "com.byescaleira.gaffer", category: "Camera")

    public init(engine: any CameraEngine, settings: CaptureSettings, context: CameraContext) {
        self.engine = engine
        self.settings = settings
        self.context = context
    }

    public var isRecording: Bool { phase == .recording }

    public var isLocked: Bool { phase == .recording }

    public var isAdjusting: Bool { phase == .adjusting }

    public var isWaiting: Bool { phase == .reading && !isOverdue }

    public var mains: MainsResolution {
        if let manual = settings.manualMains {
            return MainsResolution(frequency: manual, source: .manual)
        }
        return resolvedMains
            ?? MainsResolution(frequency: MainsFrequency(timeZone: .current), source: .timeZone)
    }

    public var isSlowMotionAvailable: Bool {
        destination == .externalSSD || capabilities?.slowMotionNeedsSSD != true
    }

    public var profile: RecordingProfile {
        var profile = settings.profile(for: mains.frequency)
        if !isSlowMotionAvailable { profile.slowMotion = false }
        return profile
    }

    public var destination: RecordingDestination {
        ssdConnected && permissions.externalStorage && !recordOnIPhoneAccepted
            ? .externalSSD : .iPhone
    }

    public var lenses: [Lens] { capabilities?.lenses ?? Lens.allCases }

    public func start() async {
        guard !hasStarted else { return }
        hasStarted = true
        startOverdueTimer()
        permissions = await engine.authorization()
        await continueAfterCamera()
    }

    public func stop() async {
        for listener in listeners { listener.cancel() }
        listeners = []
        overdueTimer?.cancel()
        overdueTimer = nil
        hasStarted = false
        await engine.stop()
    }

    public func continueGuide() async {
        guard let guide = pendingGuide else { return }
        pendingGuide = nil
        switch guide {
        case .camera:
            permissions.camera = await engine.requestCameraAccess()
            await continueAfterCamera()
        case .location:
            await prepareSession()
        case .microphone:
            microphoneAsked = true
            permissions.microphone = await engine.requestMicrophoneAccess()
            refreshNotice()
        }
    }

    public func tap(at point: CGPoint) async {
        guard canAdjust else { return }
        exposurePoint = point
        phase = .adjusting
        await engine.setExposurePoint(point)
    }

    public func setBias(_ bias: Float) async {
        guard canAdjust else { return }
        let snapped = (bias / Self.biasStep).rounded() * Self.biasStep
        exposureBias = min(max(snapped, Self.biasRange.lowerBound), Self.biasRange.upperBound)
        phase = .adjusting
        await engine.setExposureBias(exposureBias)
    }

    public func resetToAuto() async {
        guard canAdjust else { return }
        exposureBias = 0
        exposurePoint = nil
        phase = reading.isComplete ? .ready : .reading
        await engine.setExposureBias(0)
    }

    public func select(lens: Lens) async {
        guard !isLocked, !phase.isUnavailable, lens != self.lens else { return }
        do {
            try await engine.select(lens: lens)
            self.lens = lens
        } catch {
            Self.logger.error("Lens change failed")
        }
    }

    public func applyProfile() async {
        guard hasStarted, !isLocked, capabilities != nil else { return }
        guard profile != preparedProfile || mains.frequency != preparedMains else {
            refreshNotice()
            return
        }
        await configureEngine()
    }

    public struct Configuration: Equatable, Sendable {
        public let profile: RecordingProfile
        public let mains: MainsFrequency
    }

    public var configuration: Configuration {
        Configuration(profile: profile, mains: mains.frequency)
    }

    public func preview() -> AnyView { engine.preview() }

    public func setBias(fraction: Double) async {
        let span = Self.biasRange.upperBound - Self.biasRange.lowerBound
        await setBias(Self.biasRange.lowerBound + Float(min(max(fraction, 0), 1)) * span)
    }

    public func nudgeBias(up: Bool) async {
        await setBias(exposureBias + (up ? Self.biasStep : -Self.biasStep))
    }

    public func openLastTake() {
        previewedTake = lastTake?.movieURL
    }

    var canAdjust: Bool {
        switch phase {
        case .reading, .ready, .adjusting: true
        case .recording, .unavailable: false
        }
    }

    func continueAfterCamera() async {
        switch permissions.camera {
        case .notDetermined: pendingGuide = .camera
        case .denied: phase = .unavailable(.cameraDenied)
        case .authorized:
            if context.mains.needsPermission {
                pendingGuide = .location
            } else {
                await prepareSession()
            }
        }
    }

    func prepareSession() async {
        resolvedMains = await context.mains.resolve()
        ssdIdentity = engine.ssdIdentity()
        ssdConnected = ssdIdentity != nil
        await configureEngine()
        guard !phase.isUnavailable else { return }
        permissions = await engine.authorization()
        listen()
        if let identity = engine.ssdIdentity(), identity != ssdIdentity || !ssdConnected {
            await handle(.ssdConnected(identity: identity))
        }
        await refreshStorage()
    }

    func configureEngine() async {
        let profile = profile
        let mains = mains.frequency
        do {
            capabilities = try await engine.prepare(profile: profile, mains: mains, lens: lens)
            preparedProfile = profile
            preparedMains = mains
        } catch CameraError.notAuthorized {
            phase = .unavailable(.cameraDenied)
        } catch {
            phase = .unavailable(.needsAppleLog2)
        }
        refreshNotice()
    }

    private func listen() {
        guard listeners.isEmpty else { return }
        let readings = engine.readings()
        let events = engine.events()
        listeners.append(
            Task { [weak self] in
                for await reading in readings { self?.apply(reading) }
            })
        listeners.append(
            Task { [weak self] in
                for await event in events { await self?.handle(event) }
            })
    }

    private func startOverdueTimer() {
        let sleep = context.sleep
        overdueTimer = Task { [weak self] in
            do {
                try await sleep(Self.overdueDelay)
            } catch {
                return
            }
            self?.isOverdue = true
        }
    }

    func apply(_ reading: MeterReading) {
        self.reading = reading
        if phase == .reading, reading.isComplete { phase = .ready }
    }
}
