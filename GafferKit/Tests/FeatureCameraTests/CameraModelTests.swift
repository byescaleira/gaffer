import CoreGraphics
import FeatureCamera
import FeatureCore
import Foundation
import GafferCapture
import GafferDomain
import Testing

@MainActor
struct CameraModelTests {
    @Test func opensOnAutoWithTheThreeReadingsAndTheDefaultProfile() async throws {
        let harness = try CameraHarness()
        try await harness.open()
        let model = harness.model
        #expect(model.chipTexts.first == "AUTO")
        #expect(model.bandCaption == "Auto exposure")
        #expect(model.readouts.map(\.label) == ["SHUTTER", "ISO", "COLOR"])
        #expect(model.readouts.map(\.value) == ["1/50", "800", "3200K"])
        #expect(model.meterPosition != nil)
        #expect(model.histogram.count == Histogram.binCount)
        #expect(model.focalChoices.map(\.millimeters) == ["13", "24", "48", "100", "200"])
        #expect(model.focalChoices.first(where: \.isSelected)?.lens == .mm24)
        #expect(model.profile == RecordingProfile(codec: .hq, frameRate: .fps25, slowMotion: false))
        #expect(RecordingProfile.width == 3840 && RecordingProfile.height == 2160)
        #expect(model.profileRow.title == "ProRes 422 HQ")
        #expect(model.profileRow.detail == "Apple Log 2 · 4K · 25 fps")
    }

    @Test func nothingChangesBeforeOneSecondWithoutReadings() async throws {
        let harness = try CameraHarness(sleep: Sleeps.waiting)
        await harness.model.start()
        #expect(harness.model.phase == .reading)
        #expect(harness.model.isWaiting)
        #expect(harness.model.chips.isEmpty)
        #expect(harness.model.readouts.map(\.value) == ["", "", ""])
    }

    @Test func showsReadingAfterOneSecondAndFillsEachValueOnItsOwn() async throws {
        let harness = try CameraHarness()
        let model = harness.model
        await model.start()
        try await eventually { model.isOverdue }
        #expect(model.chipTexts.first == "READING")
        #expect(model.readouts.map(\.value) == ["—", "—", "—"])
        harness.engine.send(reading: MeterReading(shutterDenominator: 50))
        try await eventually { model.readouts.first?.value == "1/50" }
        #expect(model.readouts.map(\.value) == ["1/50", "—", "—"])
        #expect(model.phase == .reading)
        #expect(model.readouts[0].accessibilityLabel == "Shutter")
        #expect(model.readouts[0].accessibilityValue == "1/50 of a second")
    }

    @Test func tapAndRulerSetTheBiasAndDoubleTapReturnsToAuto() async throws {
        let harness = try CameraHarness()
        try await harness.open()
        let model = harness.model
        await model.tap(at: CGPoint(x: 240, y: 132))
        #expect(harness.engine.exposurePoint == CGPoint(x: 240, y: 132))
        #expect(model.exposurePoint == CGPoint(x: 240, y: 132))
        #expect(model.phase == .adjusting)
        await model.setBias(0.3)
        #expect(abs(model.exposureBias - 1.0 / 3.0) < 0.001)
        #expect(abs(harness.engine.exposureBias - 1.0 / 3.0) < 0.001)
        #expect(model.biasText.hasPrefix("+0"))
        #expect(model.chips.first?.text == "AUTO \(model.biasText)")
        #expect(model.chips.first?.tone == .cyan)
        await model.resetToAuto()
        #expect(model.exposureBias == 0)
        #expect(model.chipTexts.first == "AUTO")
        #expect(model.chips.first?.tone == .positive)
        #expect(model.phase == .ready)
    }

    @Test func recordingLocksTheInterfaceAndTheValuesOfTheStart() async throws {
        let harness = try CameraHarness()
        try await harness.open()
        let model = harness.model
        try await harness.record()
        #expect(model.isLocked)
        #expect(model.shutterLabel == "Stop")
        #expect(model.readouts.allSatisfy { $0.isLocked })
        await model.select(lens: .mm100)
        await model.setBias(0.6)
        await model.tap(at: .zero)
        #expect(model.lens == .mm24)
        #expect(model.exposureBias == 0)
        harness.engine.send(
            reading: MeterReading(
                shutterDenominator: 100, iso: 1600, kelvin: 5600, targetOffset: 1,
                histogram: FakeCameraEngine.sampleReading.histogram))
        try await eventually { model.reading.iso == 1600 }
        #expect(model.readouts.map(\.value) == ["1/50", "800", "3200K"])
    }

    @Test func stoppingWritesTheSidecarWithTheValuesLockedAtTheStart() async throws {
        let harness = try CameraHarness()
        try await harness.open()
        let model = harness.model
        await model.setBias(0.3)
        try await harness.record()
        await model.toggleRecording()
        let url = URL(fileURLWithPath: "/Volumes/SSD/A001/A001_C001.mov")
        let sidecar = try #require(harness.engine.sidecars[url])
        #expect(sidecar.format == "gaffer.take.v1")
        #expect(sidecar.clip == "A001_C001")
        #expect(sidecar.reel == "A001")
        #expect(sidecar.iso == 800)
        #expect(sidecar.shutterDenominator == 50)
        #expect(sidecar.kelvin == 3200)
        #expect(abs(sidecar.exposureBias - 1.0 / 3.0) < 0.001)
        #expect(sidecar.lensMillimeters == 24)
        #expect(sidecar.mainsHertz == 50)
        #expect(sidecar.mainsSource == .location)
        #expect(sidecar.framesPerSecond == 25)
        #expect(sidecar.codec == .hq)
        #expect(sidecar.device == "iPhone 17 Pro Max")
        #expect(sidecar.startedAt == Date(timeIntervalSince1970: 1_795_000_000))
        let json = try #require(String(data: try sidecar.encoded(), encoding: .utf8))
        #expect(!json.contains("latitude") && !json.contains("longitude"))
        #expect(model.lastTake?.name.fileStem == "A001_C001")
        #expect(model.lastTakeLabel == "Last take, A001_C001")
        #expect(model.exposureBias == 0)
        #expect(model.phase == .ready)
        #expect(!model.isLocked)
    }

    @Test func theClipRisesOnTheSameSSDAndTheReelRisesOnANewOne() async throws {
        let harness = try CameraHarness()
        try await harness.open()
        let model = harness.model
        try await harness.record()
        await model.toggleRecording()
        try await harness.record()
        await model.toggleRecording()
        #expect(model.lastTake?.name.fileStem == "A001_C002")
        harness.engine.send(.ssdRemoved)
        try await eventually { !model.ssdConnected }
        harness.engine.send(.ssdConnected(identity: "another-ssd"))
        try await eventually { model.ssdConnected }
        try await harness.record()
        await model.toggleRecording()
        #expect(model.lastTake?.name.fileStem == "A002_C001")
    }

    @Test func anSSDRemovedMidTakeSavesTheTakeAndOffersTheIPhone() async throws {
        let harness = try CameraHarness()
        try await harness.open()
        let model = harness.model
        try await harness.record()
        harness.engine.interrupt(.ssdRemoved)
        try await eventually { model.phase != .recording }
        #expect(model.notice == .ssdRemovedMidTake(seconds: 72))
        #expect(model.noticeContent?.title == "The SSD came off mid-take")
        #expect(model.noticeContent?.message == "Take saved up to 00:01:12")
        #expect(model.noticeContent?.action == .recordOnIPhone)
        #expect(model.noticeContent?.actionTitle == "Record on iPhone")
        #expect(harness.engine.sidecars.count == 1)
        #expect(model.lastTake?.name.fileStem == "A001_C001")
        await model.perform(noticeAction: .recordOnIPhone)
        #expect(model.destination == .iPhone)
        #expect(model.notice != .ssdRemovedMidTake(seconds: 72))
    }

    @Test(arguments: [CameraEvent.thermal(.critical), .pressureCritical])
    func criticalHeatStopsAndSavesTheTake(event: CameraEvent) async throws {
        let harness = try CameraHarness()
        try await harness.open()
        let model = harness.model
        try await harness.record()
        harness.engine.send(event)
        try await eventually { model.phase != .recording }
        #expect(harness.engine.recording == nil)
        #expect(harness.engine.sidecars.count == 1)
        #expect(model.notice == .tooHotStopped)
        #expect(model.noticeContent?.title == "The iPhone got too hot")
        #expect(model.noticeContent?.message == "Take saved. Let it cool down.")
    }

    @Test func aFullDiskClosesTheTakeAndShowsLowSpace() async throws {
        let harness = try CameraHarness()
        try await harness.open()
        let model = harness.model
        try await harness.record()
        harness.engine.interrupt(.diskFull)
        try await eventually { model.phase != .recording }
        #expect(harness.engine.sidecars.count == 1)
        #expect(model.noticeContent?.title == "Low space")
    }

    @Test func theCameraControlClickTogglesTheRecording() async throws {
        let harness = try CameraHarness()
        try await harness.open()
        let model = harness.model
        harness.engine.send(.primaryAction)
        try await eventually { model.phase == .recording }
        harness.engine.send(.primaryAction)
        try await eventually { model.phase == .ready }
        #expect(model.lastTake?.name.fileStem == "A001_C001")
    }

    @Test func theCameraControlFocalPickerUpdatesTheLens() async throws {
        let harness = try CameraHarness()
        try await harness.open()
        harness.engine.send(.lensSelected(.mm100))
        try await eventually { harness.model.lens == .mm100 }
        #expect(harness.model.focalChoices.first(where: \.isSelected)?.lens == .mm100)
        #expect(harness.engine.lens == .mm24)
    }

    @Test func theLensChangesOnlyBetweenTakes() async throws {
        let harness = try CameraHarness()
        try await harness.open()
        await harness.model.select(lens: .mm48)
        #expect(harness.model.lens == .mm48)
        #expect(harness.engine.lens == .mm48)
    }
}

@MainActor
struct TakeActivityTests {
    @Test func publishesTheTakeToTheRestOfTheApp() async throws {
        let activity = TakeActivity()
        let engine = FakeCameraEngine()
        engine.playsSample = true
        let settings = CaptureSettings(
            defaults: try #require(UserDefaults(suiteName: "take-\(UUID().uuidString)")))
        let model = CameraModel(
            engine: engine, settings: settings, context: CameraContext(takeActivity: activity))
        await model.start()
        await model.toggleRecording()
        #expect(activity.isRecording)
        await model.toggleRecording()
        #expect(!activity.isRecording)
    }
}
