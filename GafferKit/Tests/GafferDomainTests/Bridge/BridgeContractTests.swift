import Foundation
import GafferDomain
import Testing

struct BridgeContractTests {
    @Test func bothSidesComputeTheSameSixDigitCode() {
        let iPhone = PairingCode.randomHalf()
        let mac = PairingCode.randomHalf()
        let first = PairingCode.code(iPhoneHalf: iPhone, macHalf: mac)
        #expect(first == PairingCode.code(iPhoneHalf: iPhone, macHalf: mac))
        #expect(first.count == 6)
        #expect(first.allSatisfy { $0.isNumber })
        #expect(first != PairingCode.code(iPhoneHalf: iPhone, macHalf: PairingCode.randomHalf()))
    }

    @Test func pairingExpiresAfterTwoMinutes() {
        let start = Date(timeIntervalSince1970: 0)
        let request = PairingRequest(
            macID: "mac", macName: "Studio", address: "172.20.10.2", code: "123456",
            expiresAt: start.addingTimeInterval(PairingRequest.lifetime))
        #expect(!request.isExpired(at: start.addingTimeInterval(119)))
        #expect(request.isExpired(at: start.addingTimeInterval(120)))
    }

    @Test(arguments: [
        ControlMessage.hello(macID: "id", macName: "Studio", macHalf: "abc"),
        .code(iPhoneName: "iPhone", iPhoneHalf: "def"),
        .allowed(sharePort: 2049, exportPath: "/gaffer"),
        .declined, .bye,
    ])
    func controlMessagesRoundTripAsOneLine(message: ControlMessage) throws {
        let data = try message.encoded()
        #expect(data.last == 0x0A)
        #expect(data.dropLast().contains(0x0A) == false)
        let decoded = try ControlMessage.decode(line: data.dropLast())
        #expect(decoded == message)
    }

    @Test func stateKnowsWhenItRunsAndWhichMac() {
        let mac = PairedMac(id: "id", name: "Studio", address: "172.20.10.2", pairedAt: .now)
        #expect(BridgeState.serving(mac).mac == mac)
        #expect(BridgeState.pausedForTake(mac).isRunning)
        #expect(!BridgeState.stopped(.ssdRemoved).isRunning)
        #expect(BridgeState.looking.mac == nil)
    }

    @Test func resolveLayoutLivesOnTheSSD() {
        let mount = URL(fileURLWithPath: "/Users/someone/GafferSSD")
        let paths = ResolveLayout.paths(in: mount).map { $0.path(percentEncoded: false) }
        #expect(paths.first == "/Users/someone/GafferSSD/Resolve/Cache")
        #expect(paths.count == 5)
        let text = ResolveLayout.settingsText(mount: mount)
        #expect(text.contains("/Users/someone/GafferSSD/Resolve/Renders"))
        #expect(text.contains("Nothing needs to be copied to the Mac."))
    }
}
