import Foundation

public struct ShareRouter: Sendable {
    let nfs: NFSProgram
    let mount = MountProgram()

    public init(root: URL, readOnly: Bool, handleStorage: URL? = nil) {
        nfs = NFSProgram(
            handles: ShareHandles(root: root, storage: handleStorage), readOnly: readOnly)
    }

    public func saveHandles() async {
        await nfs.handles.save()
    }

    public func reply(to record: Data) async -> Data? {
        guard let call = try? RPCCall(record) else { return nil }
        let accept: RPCAccept =
            switch (call.program, call.version) {
            case (NFSProgram.number, NFSProgram.version):
                await nfs.handle(procedure: call.procedure, arguments: call.arguments)
            case (MountProgram.number, MountProgram.version):
                mount.handle(procedure: call.procedure, arguments: call.arguments)
            case (NFSProgram.number, _), (MountProgram.number, _):
                .programMismatch(low: 3, high: 3)
            default:
                .programUnavailable
            }
        return RPCReply.encode(xid: call.xid, accept)
    }
}

public struct SharePeerGate: Sendable, Equatable {
    public private(set) var pinnedHost: String?
    public let admitsLoopback: Bool

    public init(pinnedHost: String? = nil, admitsLoopback: Bool = false) {
        self.pinnedHost = pinnedHost
        self.admitsLoopback = admitsLoopback
    }

    public mutating func admits(host: String, isLoopback: Bool, isLocal: Bool) -> Bool {
        if isLoopback { return admitsLoopback }
        guard isLocal else { return false }
        guard let pinnedHost else {
            self.pinnedHost = host
            return true
        }
        return pinnedHost == host
    }
}
