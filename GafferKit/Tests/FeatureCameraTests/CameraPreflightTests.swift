import FeatureCamera
import FeatureCore
import Foundation
import GafferCapture
import GafferDomain
import Testing

@MainActor
struct CameraPreflightTests {
    @Test func everythingRightShowsReadyToRecordAndTheChecklist() async throws {
        let harness = try CameraHarness()
        try await harness.open()
        let model = harness.model
        harness.engine.send(.audioSignal(true))
        try await eventually { model.audioSignal == true }
        #expect(model.notice == nil)
        #expect(model.chipTexts.contains("READY TO RECORD"))
        let rows = Dictionary(uniqueKeysWithValues: model.checkRows.map { ($0.kind, $0) })
        #expect(rows[.ssd]?.title == "SSD")
        #expect(rows[.ssd]?.value.contains("412") == true)
        #expect(rows[.ssd]?.value.hasSuffix("1 h 33") == true)
        #expect(rows[.audio]?.value == "OK")
        #expect(rows[.temperature]?.value == "Normal")
        #expect(rows[.battery]?.value.contains("82") == true)
        #expect(rows[.mains]?.value == "50 Hz")
    }

    @Test func withoutTheSSDItOffersTheIPhoneAndDropsSlowMotion() async throws {
        let harness = try CameraHarness(engine: FakeCameraEngine(ssdFreeBytes: nil))
        harness.settings.slowMotion = true
        try await harness.open()
        let model = harness.model
        let minutes = StorageStatus(destination: .iPhone, freeBytes: 170_000_000_000)
            .minutesLeft(profile: RecordingProfile(frameRate: .fps25))
        #expect(model.notice == .noSSD(minutesOnIPhone: minutes))
        #expect(model.noticeContent?.title == "Connect the SSD")
        #expect(
            model.noticeContent?.message
                == "Without it, ProRes HQ records on the iPhone: about \(minutes) min fit.")
        #expect(model.noticeContent?.actionTitle == "Record on iPhone")
        #expect(!model.isSlowMotionAvailable)
        #expect(!model.profile.slowMotion)
        await model.perform(noticeAction: .recordOnIPhone)
        #expect(model.recordOnIPhoneAccepted)
        #expect(model.destination == .iPhone)
        #expect(model.notice == nil)
    }

    @Test func lowSpaceOffersProRes422AndRecalculates() async throws {
        let perMinute = RecordingProfile(frameRate: .fps25).bytesPerSecond * 60
        let harness = try CameraHarness(
            engine: FakeCameraEngine(ssdFreeBytes: Int64(perMinute * 9.5)))
        try await harness.open()
        let model = harness.model
        #expect(model.notice == .lowSpace(minutes: 9))
        #expect(model.noticeContent?.title == "9 min left on the SSD")
        #expect(model.noticeContent?.actionTitle == "Use ProRes 422")
        await model.perform(noticeAction: .useProRes422)
        #expect(harness.settings.codec == .standard)
        #expect(model.profile.codec == .standard)
        let minutes = try #require(model.ssdStorage).minutesLeft(profile: model.profile)
        #expect(minutes >= 13)
        #expect(model.notice == nil)
    }

    @Test func lessThanAMinuteBlocksTheShutter() async throws {
        let harness = try CameraHarness(engine: FakeCameraEngine(ssdFreeBytes: 2_000_000_000))
        try await harness.open()
        let model = harness.model
        #expect(model.blocksRecording)
        await model.toggleRecording()
        #expect(harness.engine.recording == nil)
        #expect(model.phase != .recording)
        #expect(model.notice == .noSpace)
        #expect(model.noticeContent?.title == "No space left to record")
    }

    @Test func gotItFoldsTheHeatIntoAChipThatReturnsWhenItGetsWorse() async throws {
        let harness = try CameraHarness()
        try await harness.open()
        let model = harness.model
        harness.engine.send(.thermal(.serious))
        try await eventually { model.notice == .hot }
        #expect(model.noticeContent?.title == "The iPhone is hot")
        #expect(model.noticeContent?.actionTitle == "Got it")
        await model.perform(noticeAction: .acknowledge)
        #expect(model.hotAcknowledged)
        #expect(model.notice == nil)
        #expect(model.chipTexts.contains("HOT"))
        harness.engine.send(.thermal(.critical))
        try await eventually { model.notice == .hot }
        #expect(model.noticeContent?.tone == .negative)
    }

    @Test func noSSDWinsOverHeatAndHeatShowsOnceTheSSDConnects() async throws {
        let engine = FakeCameraEngine(ssdFreeBytes: nil)
        let harness = try CameraHarness(engine: engine)
        try await harness.open()
        let model = harness.model
        engine.send(.thermal(.serious))
        try await eventually { model.thermal == .serious }
        #expect(
            model.notice
                == .noSSD(
                    minutesOnIPhone: model.iPhoneStorage?.minutesLeft(profile: model.profile) ?? 0))
        engine.ssdFreeBytes = 412_000_000_000
        engine.send(.ssdConnected(identity: "fake-ssd"))
        try await eventually { model.notice == .hot }
    }

    @Test func anSSDAllowedAfterLaunchRecordsOnTheSSD() async throws {
        let engine = FakeCameraEngine(
            permissions: CameraPermissions(
                camera: .authorized, microphone: true, externalStorage: false),
            ssdFreeBytes: nil)
        let harness = try CameraHarness(engine: engine)
        try await harness.open()
        let model = harness.model
        #expect(model.destination == .iPhone)
        engine.permissions.externalStorage = true
        engine.ssdFreeBytes = 412_000_000_000
        engine.send(.ssdConnected(identity: "fake-ssd"))
        try await eventually { model.destination == .externalSSD }
    }

    @Test func aCheckWithoutAnswerShowsCheckingAfterOneSecond() async throws {
        let harness = try CameraHarness(battery: nil)
        try await harness.open()
        let rows = Dictionary(uniqueKeysWithValues: harness.model.checkRows.map { ($0.kind, $0) })
        #expect(rows[.battery]?.value == "—")
        #expect(rows[.battery]?.detail == "Checking…")
        #expect(rows[.audio]?.value == "—")
        #expect(rows[.temperature]?.value == "Normal")
    }

    @Test func aCheckWithoutAnswerChangesNothingBeforeOneSecond() async throws {
        let harness = try CameraHarness(sleep: Sleeps.waiting, battery: nil)
        await harness.model.start()
        let rows = Dictionary(uniqueKeysWithValues: harness.model.checkRows.map { ($0.kind, $0) })
        #expect(rows[.battery]?.value == "")
        #expect(rows[.audio]?.value == "")
    }

    @Test func aDeniedMicrophoneRecordsWithoutAudio() async throws {
        let engine = FakeCameraEngine(
            permissions: CameraPermissions(
                camera: .authorized, microphone: false, externalStorage: true))
        let harness = try CameraHarness(engine: engine)
        try await harness.open()
        let model = harness.model
        await model.toggleRecording()
        #expect(model.pendingGuide == .microphone)
        #expect(engine.recording == nil)
        await model.continueGuide()
        #expect(model.pendingGuide == nil)
        try await harness.record()
        #expect(model.chipTexts.contains("NO AUDIO"))
        let audio = try #require(model.checkRows.first { $0.kind == .audio })
        #expect(audio.value == "No access")
        #expect(audio.action == .openSettings)
        await model.perform(noticeAction: .openSettings)
        #expect(model.settingsRequests == 1)
        await model.toggleRecording()
        #expect(engine.sidecars.values.first?.audio == false)
    }

    @Test func deniedExternalStorageWarnsAndRecordsOnTheIPhone() async throws {
        let engine = FakeCameraEngine(
            permissions: CameraPermissions(
                camera: .authorized, microphone: true, externalStorage: false))
        let harness = try CameraHarness(engine: engine)
        try await harness.open()
        let model = harness.model
        #expect(model.notice == .externalStorageDenied)
        #expect(model.noticeContent?.title == "SSD access is off")
        #expect(model.noticeContent?.actionTitle == "Open Settings")
        #expect(model.destination == .iPhone)
        try await harness.record()
        #expect(engine.recording?.destination == .iPhone)
    }
}
