import Foundation
import GafferDomain
import Testing

@testable import FeatureBridge

@MainActor
final class RecordingActivity: BridgeActivityTracking {
    private(set) var updates: [BridgeActivityState] = []
    private(set) var finished: BridgeActivityState?
    private(set) var ended = false

    func start(_ state: BridgeActivityState) -> Bool { true }
    func update(_ state: BridgeActivityState) { updates.append(state) }
    func finish(_ state: BridgeActivityState) { finished = state }
    func end() { ended = true }
}

@MainActor
struct BridgePartsTests {
    @Test func splitsControlLines() throws {
        var buffer = Data()
        buffer.append(try ControlMessage.bye.encoded())
        buffer.append(try ControlMessage.declined.encoded())
        buffer.append(Data("{\"by".utf8))
        let lines = ControlLines.split(&buffer)
        #expect(try lines.map(ControlMessage.decode(line:)) == [.bye, .declined])
        #expect(buffer == Data("{\"by".utf8))
    }

    @Test func classifiesTheNetwork() {
        #expect(BridgeNetwork.classify(localAddress: "172.20.10.1", isWired: false) == .hotspot)
        #expect(BridgeNetwork.classify(localAddress: "192.168.1.4", isWired: false) == .wifi)
        #expect(BridgeNetwork.classify(localAddress: "192.168.1.4", isWired: true) == .cable)
        #expect(BridgeNetwork.classify(localAddress: nil, isWired: false) == .none)
        #expect(
            BridgeNetwork.current(addresses: ["192.168.1.4", "172.20.10.1"]).network == .hotspot)
    }

    @Test func speedTestCleansUp() async throws {
        let root = FileManager.default.temporaryDirectory.appending(
            path: "speed-\(UUID().uuidString)")
        try FileManager.default.createDirectory(at: root, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: root) }
        let result = try await SpeedTest.run(in: root, bytes: 2 * 1_048_576)
        #expect(result.readBytesPerSecond > 0)
        #expect(result.writeBytesPerSecond > 0)
        #expect(try FileManager.default.contentsOfDirectory(atPath: root.path()).isEmpty)
    }

    @Test func formatsTheCodeAndTheBar() {
        #expect(BridgeModel.spacedCode("418207") == "418 207")
        #expect(BridgeModel.fraction(of: 60_000_000) == 0.5)
        #expect(BridgeModel.fraction(of: 500_000_000) == 1)
        #expect(SpeedScale.mark == 74_000_000)
    }

    @Test func liveActivityUpdatesAtMostEveryTwoSeconds() async throws {
        let harness = try BridgeHarness()
        let activity = RecordingActivity()
        let model = harness.model(activity: activity)
        await model.turnOn()
        model.tick()
        harness.advance(1)
        model.pushActivity(force: true)
        model.tick()
        #expect(activity.updates.count == 1)
        harness.advance(1.5)
        model.tick()
        #expect(activity.updates.count == 2)
        await model.turnOff()
        #expect(activity.ended)
    }

    @Test func liveActivityShowsTheStopWhenIOSEndsIt() async throws {
        let harness = try BridgeHarness()
        let activity = RecordingActivity()
        let model = harness.model(activity: activity)
        await model.turnOn()
        await model.stop(reason: .systemEnded)
        #expect(activity.finished?.isStopped == true)
        #expect(model.statusTitle == "The bridge stopped. Turn it on again.")
    }
}
