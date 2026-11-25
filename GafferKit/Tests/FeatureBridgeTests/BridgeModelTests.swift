import FeatureCore
import Foundation
import GafferDomain
import GafferShare
import Testing

@testable import FeatureBridge

@MainActor
func eventually(_ condition: @MainActor () -> Bool) async -> Bool {
    for _ in 0..<100 {
        if condition() { return true }
        try? await Task.sleep(for: .milliseconds(10))
    }
    return condition()
}

@MainActor
struct BridgeModelTests {
    let harness: BridgeHarness
    let model: BridgeModel

    init() throws {
        harness = try BridgeHarness()
        model = harness.model()
    }

    func hello(_ connection: FakeConnection, id: String = "mac-1", name: String = "Studio") {
        harness.listener.connect(connection)
        connection.deliver(.hello(macID: id, macName: name, macHalf: "mac-half"))
    }

    func pairedMac(id: String = "mac-1", address: String = "10.0.0.9") {
        BridgePairedStore(defaults: harness.defaults).save(
            PairedMac(id: id, name: "Studio", address: address, pairedAt: harness.now))
    }

    @Test func turningOnLooksForTheMac() async {
        await model.turnOn()
        #expect(model.state == .looking)
        #expect(model.statusTitle == "Looking for your Mac")
        #expect(harness.server.root == harness.root)
        #expect(harness.server.allowed.isEmpty)
        #expect(harness.listener.name == "Rafa's iPhone")
    }

    @Test func staysOffWithoutTheSSD() async {
        harness.isConnected = false
        model.refreshDrive()
        #expect(!model.canTurnOn)
        await model.turnOn()
        #expect(model.state == .off)
        #expect(harness.server.root == nil)
    }

    @Test func waitsForTheSSDFolderAndRemembersTheChoice() {
        harness.folder = nil
        model.refreshDrive()
        #expect(!model.canTurnOn)
        #expect(model.switchFooter == "Choose the SSD folder to serve it to the Mac.")
        let folder = URL(fileURLWithPath: "/private/var/mobile/SSD")
        model.chooseFolder(folder)
        #expect(harness.chosen == folder)
        #expect(model.folderName == "SSD")
        #expect(model.canTurnOn)
    }

    @Test func aPairedMacComesBackWithoutTheGuide() async {
        pairedMac()
        await model.turnOn()
        let connection = FakeConnection(address: "172.20.10.2")
        hello(connection)
        #expect(
            connection.sent == [
                .code(iPhoneName: "Rafa's iPhone", iPhoneHalf: "half-1"),
                .allowed(sharePort: 2049, exportPath: "/gaffer"),
            ])
        #expect(model.mac?.address == "172.20.10.2")
        #expect(model.statusTitle == "Serving to Studio")
        #expect(harness.server.allowed == ["172.20.10.2"])
        #expect(model.network == .hotspot)
        #expect(
            BridgePairedStore(defaults: harness.defaults).mac(id: "mac-1")?.address == "172.20.10.2"
        )
    }

    @Test func aNewMacPairsWhenAllowed() async throws {
        await model.turnOn()
        let connection = FakeConnection(address: "172.20.10.3")
        hello(connection)
        let request = try #require(model.pairing)
        #expect(model.state == .pairing(request))
        #expect(request.code == PairingCode.code(iPhoneHalf: "half-1", macHalf: "mac-half"))
        #expect(request.expiresAt == harness.now.addingTimeInterval(120))
        #expect(request.address == "172.20.10.3")
        #expect(connection.sent == [.code(iPhoneName: "Rafa's iPhone", iPhoneHalf: "half-1")])
        #expect(harness.server.allowed.isEmpty)
        model.allowPairing()
        #expect(connection.sent.last == .allowed(sharePort: 2049, exportPath: "/gaffer"))
        #expect(model.state == .serving(try #require(model.mac)))
        #expect(harness.server.allowed == ["172.20.10.3"])
        #expect(BridgePairedStore(defaults: harness.defaults).mac(id: "mac-1") != nil)
    }

    @Test func declineSendsDeclinedAndSavesNothing() async {
        await model.turnOn()
        let connection = FakeConnection(address: "172.20.10.3")
        hello(connection)
        model.declinePairing()
        #expect(connection.sent.last == .declined)
        #expect(model.state == .looking)
        #expect(BridgePairedStore(defaults: harness.defaults).load().isEmpty)
    }

    @Test func theCodeExpiresAfterTwoMinutes() async {
        await model.turnOn()
        let connection = FakeConnection(address: "172.20.10.3")
        hello(connection)
        harness.advance(119)
        model.tick()
        #expect(model.pairing != nil)
        harness.advance(2)
        model.tick()
        #expect(model.pairing == nil)
        #expect(model.state == .looking)
        #expect(connection.sent.last == .declined)
        model.allowPairing()
        #expect(harness.server.allowed.isEmpty)
    }

    @Test func onlyOneMacAtATime() async {
        pairedMac(id: "mac-1")
        pairedMac(id: "mac-2")
        await model.turnOn()
        hello(FakeConnection(address: "172.20.10.2"), id: "mac-1")
        #expect(harness.server.allowed == ["172.20.10.2"])
        hello(FakeConnection(address: "172.20.10.4"), id: "mac-2")
        #expect(harness.server.allowed == ["172.20.10.4"])
        hello(FakeConnection(address: "172.20.10.5"), id: "mac-3", name: "Air")
        model.allowPairing()
        #expect(harness.server.allowed == ["172.20.10.5"])
        #expect(model.mac?.name == "Air")
    }

    @Test func byeReleasesTheMac() async {
        pairedMac()
        await model.turnOn()
        let connection = FakeConnection(address: "172.20.10.2")
        hello(connection)
        connection.deliver(.bye)
        #expect(connection.isClosed)
        #expect(model.state == .looking)
        #expect(harness.server.allowed.isEmpty)
    }

    @Test func pausesDuringTheTake() async {
        pairedMac()
        await model.turnOn()
        hello(FakeConnection(address: "172.20.10.2"))
        harness.take.update(isRecording: true)
        #expect(await eventually { harness.server.isPaused })
        #expect(model.statusTitle == "Paused while recording")
        if case .pausedForTake = model.state {} else { Issue.record("not paused: \(model.state)") }
        harness.take.update(isRecording: false)
        #expect(await eventually { !harness.server.isPaused })
        #expect(model.statusTitle == "Serving to Studio")
    }

    @Test func stopsWhenTheSSDComesOff() async {
        pairedMac()
        await model.turnOn()
        let connection = FakeConnection(address: "172.20.10.2")
        hello(connection)
        harness.isReachable = false
        model.tick()
        #expect(await eventually { harness.server.stops == 1 })
        #expect(model.state == .stopped(.ssdRemoved))
        #expect(model.statusTitle == "The SSD came off. The Mac lost the drive.")
        #expect(connection.sent.last == .bye)
    }

    @Test func aRejectedMacBecomesANotice() async {
        pairedMac()
        await model.turnOn()
        hello(FakeConnection(address: "172.20.10.2"))
        harness.server.emit(.rejected(address: "172.20.10.2"))
        harness.server.emit(.rejected(address: "192.168.1.9"))
        #expect(await eventually { model.stranger != nil })
        #expect(model.strangerTitle == "A Mac at 192.168.1.9 tried to connect")
        model.ignoreStranger()
        #expect(model.stranger == nil)
    }

    @Test func pairItPairsTheMacThatTried() async {
        await model.turnOn()
        let connection = FakeConnection(address: "192.168.1.9")
        hello(connection)
        model.declinePairing()
        harness.server.emit(.rejected(address: "192.168.1.9"))
        #expect(await eventually { model.stranger != nil })
        model.pairStranger()
        #expect(model.pairing?.address == "192.168.1.9")
        #expect(model.stranger == nil)
    }

    @Test func warnsAboutTheNetworkAfterThirtySeconds() async {
        await model.turnOn()
        harness.advance(29)
        model.evaluateNetwork()
        #expect(!model.isNetworkIsolated)
        harness.advance(2)
        model.evaluateNetwork()
        #expect(model.isNetworkIsolated)
        hello(FakeConnection(address: "172.20.10.3"))
        #expect(!model.isNetworkIsolated)
    }

    @Test func aMacThatShowsUpKeepsTheNetworkQuiet() async {
        await model.turnOn()
        hello(FakeConnection(address: "172.20.10.3"))
        harness.advance(60)
        model.evaluateNetwork()
        #expect(!model.isNetworkIsolated)
    }

    @Test func turningOffStopsTheServer() async {
        pairedMac()
        await model.turnOn()
        let connection = FakeConnection(address: "172.20.10.2")
        hello(connection)
        await model.setOn(false)
        #expect(model.state == .off)
        #expect(model.statusTitle == "Off")
        #expect(harness.server.stops == 1)
        #expect(connection.sent.last == .bye)
        #expect(connection.isClosed)
    }

    @Test func meterAndSpeedTestShowTheNumbers() async {
        await model.turnOn()
        model.tick()
        #expect(model.speedText == "83 MB/s")
        #expect(model.meter.bytesTransferred == 4_000_000)
        await model.testSpeed()
        #expect(model.speed?.readBytesPerSecond == 83_000_000)
    }
}
