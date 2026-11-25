import FeatureCore
import Foundation
import GafferCapture
import GafferDomain

extension CameraModel {
    public static let iPhoneDrive = "iPhone"

    public var canRecord: Bool {
        switch phase {
        case .reading, .ready, .adjusting: capabilities != nil
        case .recording: true
        case .unavailable: false
        }
    }

    public func toggleRecording() async {
        if isRecording {
            await stopRecording()
        } else {
            await startRecording()
        }
    }

    func startRecording() async {
        guard canRecord, permissions.camera == .authorized else { return }
        if let storage = storage(for: destination),
            storage.minutesLeft(profile: profile) < StorageStatus.noSpaceMinutes
        {
            noSpaceTapped = true
            refreshNotice()
            return
        }
        if !permissions.microphone, !microphoneAsked {
            pendingGuide = .microphone
            return
        }
        let destination = destination
        let drive = destination == .externalSSD ? (ssdIdentity ?? "") : Self.iPhoneDrive
        let driveChanged = lastDrive.map { $0 != drive } ?? false
        let name = TakeName.next(after: lastName, driveChanged: driveChanged)
        let startedAt = context.now()
        let profile = profile
        let mains = mains
        do {
            let locked = try await engine.startRecording(name: name, destination: destination)
            activeTake = ActiveTake(
                name: name, startedAt: startedAt, locked: locked, profile: profile, mains: mains,
                destination: destination)
            lastName = name
            lastDrive = drive
            eventNotice = nil
            stoppedForSpace = false
            phase = .recording
        } catch CameraError.noSpace {
            noSpaceTapped = true
        } catch {
            Self.logger.error("Recording did not start")
        }
        refreshNotice()
    }

    func stopRecording() async {
        guard isRecording else { return }
        do {
            let result = try await engine.stopRecording()
            await finish(result, interruption: result.interruption)
        } catch {
            Self.logger.error("Recording did not stop cleanly")
            activeTake = nil
            await returnToAuto()
        }
    }

    func stopForHeat() async {
        guard isRecording else { return }
        do {
            let result = try await engine.stopRecording()
            await finish(result, interruption: .tooHot)
        } catch {
            Self.logger.error("Recording did not stop for heat")
        }
    }

    func finish(_ result: TakeResult, interruption: TakeInterruption?) async {
        guard let take = activeTake else { return }
        activeTake = nil
        let sidecar = TakeSidecar(
            name: take.name, startedAt: take.startedAt, durationSeconds: result.durationSeconds,
            device: context.deviceName, profile: take.profile, locked: take.locked,
            mains: take.mains.frequency, mainsSource: take.mains.source, audio: result.audio)
        await write(sidecar, beside: result.movieURL)
        lastTake = LastTake(name: take.name, movieURL: result.movieURL)
        switch interruption {
        case .ssdRemoved:
            eventNotice = .ssdRemovedMidTake(seconds: Int(result.durationSeconds.rounded(.down)))
        case .tooHot:
            eventNotice = .tooHotStopped
        case .diskFull:
            stoppedForSpace = true
            eventNotice = .lowSpace(minutes: 0)
        case nil:
            break
        }
        await returnToAuto()
        await refreshStorage()
    }

    func write(_ sidecar: TakeSidecar, beside movieURL: URL) async {
        do {
            try await engine.writeSidecar(sidecar, beside: movieURL)
        } catch {
            Self.logger.error("Take sidecar was not written; kept in memory to retry")
            pendingSidecars.append((sidecar, movieURL))
        }
    }

    func retryPendingSidecars() async {
        let pending = pendingSidecars
        pendingSidecars = []
        for item in pending {
            await write(item.sidecar, beside: item.movieURL)
        }
    }

    func returnToAuto() async {
        exposureBias = 0
        exposurePoint = nil
        phase = reading.isComplete ? .ready : .reading
        await engine.setExposureBias(0)
        await applyProfile()
    }

    func handle(_ event: CameraEvent) async {
        switch event {
        case .ssdConnected(let identity):
            ssdIdentity = identity
            ssdConnected = true
            permissions = await engine.authorization()
            recordOnIPhoneAccepted = false
            await refreshStorage()
            await retryPendingSidecars()
            await applyProfile()
        case .ssdRemoved:
            ssdConnected = false
            await refreshStorage()
        case .thermal(let level):
            thermal = level
            if level < .serious { hotAcknowledged = false }
            if level == .critical { await stopForHeat() }
        case .pressureCritical:
            await stopForHeat()
        case .audioSignal(let signal):
            audioSignal = signal
        case .recordingFinished(let result):
            await finish(result, interruption: result.interruption)
        case .primaryAction:
            await toggleRecording()
        case .lensSelected(let lens):
            if !isLocked { self.lens = lens }
        }
        refreshNotice()
    }
}
