import FeatureCamera
import FeatureCore
import Foundation
import GafferCapture
import GafferDomain
import Testing

@MainActor
final class FixedMains: MainsResolving {
    let resolution: MainsResolution
    let needsPermission: Bool
    private(set) var resolutions = 0

    init(
        _ frequency: MainsFrequency = .hz50, source: MainsSource = .location,
        needsPermission: Bool = false
    ) {
        resolution = MainsResolution(frequency: frequency, source: source)
        self.needsPermission = needsPermission
    }

    func resolve() async -> MainsResolution {
        resolutions += 1
        return resolution
    }
}

enum Sleeps {
    static let elapsed: @Sendable (Duration) async throws -> Void = { _ in }
    static let waiting: @Sendable (Duration) async throws -> Void = { _ in
        try await Task.sleep(for: .seconds(3600))
    }
}

@MainActor
struct CameraHarness {
    let engine: FakeCameraEngine
    let settings: CaptureSettings
    let mains: FixedMains
    let model: CameraModel

    init(
        engine: FakeCameraEngine = FakeCameraEngine(),
        mains: FixedMains = FixedMains(),
        sleep: @escaping @Sendable (Duration) async throws -> Void = Sleeps.elapsed,
        battery: Int? = 82
    ) throws {
        let suite = "camera.tests.\(UUID().uuidString)"
        let defaults = try #require(UserDefaults(suiteName: suite))
        defaults.removePersistentDomain(forName: suite)
        self.engine = engine
        self.mains = mains
        settings = CaptureSettings(defaults: defaults)
        model = CameraModel(
            engine: engine, settings: settings,
            context: CameraContext(
                mains: mains, batteryLevel: { battery }, sleep: sleep,
                now: { Date(timeIntervalSince1970: 1_795_000_000) }, deviceName: "iPhone 17 Pro Max"
            ))
    }

    func open(reading: MeterReading? = FakeCameraEngine.sampleReading) async throws {
        await model.start()
        if let reading {
            try await eventually {
                engine.send(reading: reading)
                return model.phase == .ready
            }
        }
    }

    func record() async throws {
        await model.toggleRecording()
        #expect(model.phase == .recording)
    }
}

@MainActor
func eventually(
    _ condition: @MainActor () -> Bool, sourceLocation: SourceLocation = #_sourceLocation
) async throws {
    for _ in 0..<200 {
        if condition() { return }
        try await Task.sleep(for: .milliseconds(10))
    }
    Issue.record("Condition never became true", sourceLocation: sourceLocation)
}
