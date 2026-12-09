import Foundation
import GafferDomain

struct ControlHello: Equatable {
    let macID: String
    let macName: String
    let macHalf: String
}

extension BridgeModel {
    public func allowPairing() {
        guard let pairing else { return }
        let peer = pairingPeer.flatMap { peers[$0] }
        self.pairing = nil
        pairingPeer = nil
        guard let peer else { return }
        let mac = PairedMac(
            id: pairing.macID, name: pairing.macName, address: pairing.address,
            pairedAt: environment.now())
        paired.save(mac)
        admit(mac, via: ObjectIdentifier(peer))
        peer.send(
            .allowed(sharePort: BridgeConstants.sharePort, exportPath: BridgeConstants.exportPath))
    }

    public func declinePairing() {
        guard pairing != nil else { return }
        let peer = pairingPeer.flatMap { peers[$0] }
        pairing = nil
        pairingPeer = nil
        peer?.send(.declined)
    }

    public func pairStranger() {
        guard let address = stranger else { return }
        stranger = nil
        guard
            let (id, hello) = hellos.first(where: { peers[$0.key]?.address == address }),
            let peer = peers[id]
        else { return }
        greet(hello, from: peer)
    }

    public func ignoreStranger() {
        stranger = nil
    }

    func startListening() {
        let listener = environment.makeListener()
        self.listener = listener
        listener.start(
            name: environment.deviceName,
            accept: { [weak self] connection in self?.accept(connection) },
            failed: { [weak self] in
                Task { await self?.stop(reason: .systemEnded) }
            })
    }

    func accept(_ connection: any BridgeControlConnection) {
        guard isOn else {
            connection.close()
            return
        }
        let id = ObjectIdentifier(connection)
        peers[id] = connection
        connection.start(
            receive: { [weak self, weak connection] message in
                guard let self, let connection else { return }
                self.receive(message, from: connection)
            },
            closed: { [weak self] in self?.closed(id, releasesMac: false) })
    }

    func receive(_ message: ControlMessage, from connection: any BridgeControlConnection) {
        let id = ObjectIdentifier(connection)
        guard isOn, peers[id] != nil else { return }
        switch message {
        case .hello(let macID, let macName, let macHalf):
            let hello = ControlHello(macID: macID, macName: macName, macHalf: macHalf)
            hellos[id] = hello
            greet(hello, from: connection)
        case .bye:
            closed(id, releasesMac: true)
            connection.close()
        case .code, .allowed, .declined:
            break
        }
    }

    func closed(_ id: ObjectIdentifier, releasesMac: Bool) {
        guard peers.removeValue(forKey: id) != nil else { return }
        hellos[id] = nil
        if pairingPeer == id {
            pairing = nil
            pairingPeer = nil
        }
        guard macPeer == id else { return }
        macPeer = nil
        guard releasesMac else { return }
        mac = nil
        server?.setAllowed([])
        pushActivity(force: true)
    }

    private func greet(_ hello: ControlHello, from connection: any BridgeControlConnection) {
        let id = ObjectIdentifier(connection)
        macSeen = true
        isNetworkIsolated = false
        network = connection.network
        let half = environment.randomHalf()
        connection.send(.code(iPhoneName: environment.deviceName, iPhoneHalf: half))
        if let known = paired.mac(id: hello.macID) {
            let mac = PairedMac(
                id: known.id, name: hello.macName, address: connection.address,
                pairedAt: known.pairedAt)
            paired.save(mac)
            admit(mac, via: id)
            connection.send(
                .allowed(
                    sharePort: BridgeConstants.sharePort, exportPath: BridgeConstants.exportPath))
            return
        }
        if let previous = pairingPeer, previous != id { peers[previous]?.send(.declined) }
        pairing = PairingRequest(
            macID: hello.macID, macName: hello.macName, address: connection.address,
            code: PairingCode.code(iPhoneHalf: half, macHalf: hello.macHalf),
            expiresAt: environment.now().addingTimeInterval(PairingRequest.lifetime))
        pairingPeer = id
    }

    private func admit(_ mac: PairedMac, via id: ObjectIdentifier) {
        self.mac = mac
        macPeer = id
        network = peers[id]?.network ?? network
        server?.setAllowed([mac.address])
        if stranger == mac.address { stranger = nil }
        pushActivity(force: true)
    }
}
