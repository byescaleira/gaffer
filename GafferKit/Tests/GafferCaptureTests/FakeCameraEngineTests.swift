import Foundation
import GafferCapture
import GafferDomain
import Testing

@MainActor
struct FakeCameraEngineTests {
    @Test func locksTheValuesAtTheStartOfTheTake() async throws {
        let engine = FakeCameraEngine()
        await engine.setExposureBias(0.3)
        let locked = try await engine.startRecording(name: .first, destination: .externalSSD)
        #expect(locked.exposureBias == 0.3)
        #expect(locked.shutterDenominator == 50)
        await #expect(throws: CameraError.recordingFailed) { try await engine.select(lens: .mm100) }
        let result = try await engine.stopRecording()
        #expect(result.name.fileStem == "A001_C001")
        #expect(result.interruption == nil)
    }

    @Test func refusesDevicesWithoutAppleLog2() async {
        let engine = FakeCameraEngine(
            capabilities: CameraCapabilities(
                supportsAppleLog2: false, lenses: [.mm24], slowMotionNeedsSSD: true,
                hasCameraControl: false))
        await #expect(throws: CameraError.noAppleLog2) {
            _ = try await engine.prepare(
                profile: RecordingProfile(frameRate: .fps25), mains: .hz50, lens: .mm24)
        }
    }

    @Test func reportsBothDestinations() async {
        let engine = FakeCameraEngine(ssdFreeBytes: nil)
        #expect(await engine.storage(destination: .externalSSD) == nil)
        #expect(await engine.storage(destination: .iPhone)?.freeBytes == 170_000_000_000)
        #expect(engine.ssdIdentity() == nil)
    }

    @Test func servesAFolderOnlyWithTheSSD() throws {
        let engine = FakeCameraEngine()
        let root = try #require(engine.externalRootURL())
        #expect(FileManager.default.fileExists(atPath: root.path(percentEncoded: false)))
        engine.ssdFreeBytes = nil
        #expect(engine.externalRootURL() == nil)
    }
}
