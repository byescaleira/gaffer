import Foundation

public enum ShareAccess: Sendable, Equatable {
    case serve
    case paused
    case refused
}

public struct ShareRouter: Sendable {
    let nfs: NFSProgram
    let mount = MountProgram()

    public init(
        root: URL, readOnly: Bool, handleStorage: URL? = nil, meter: TransferMeter = TransferMeter()
    ) {
        nfs = NFSProgram(
            handles: ShareHandles(root: root, storage: handleStorage), readOnly: readOnly,
            meter: meter)
    }

    public func saveHandles() async {
        await nfs.handles.save()
    }

    public func reply(to record: Data, access: ShareAccess = .serve) async -> Data? {
        guard let call = try? RPCCall(record) else { return nil }
        let accept: RPCAccept =
            switch (call.program, call.version) {
            case (NFSProgram.number, NFSProgram.version):
                await nfs(call, access: access)
            case (MountProgram.number, MountProgram.version):
                mount.handle(procedure: call.procedure, arguments: call.arguments, access: access)
            case (NFSProgram.number, _), (MountProgram.number, _):
                .programMismatch(low: 3, high: 3)
            default:
                .programUnavailable
            }
        return RPCReply.encode(xid: call.xid, accept)
    }

    private func nfs(_ call: RPCCall, access: ShareAccess) async -> RPCAccept {
        switch access {
        case .serve: await nfs.handle(procedure: call.procedure, arguments: call.arguments)
        case .paused: NFSProgram.refusal(.jukebox, procedure: call.procedure)
        case .refused: NFSProgram.refusal(.access, procedure: call.procedure)
        }
    }
}

public struct SharePeerGate: Sendable, Equatable {
    public var allowed: Set<String>
    public var isPaused: Bool
    public let admitsLoopback: Bool

    public init(allowed: Set<String> = [], isPaused: Bool = false, admitsLoopback: Bool = false) {
        self.allowed = allowed
        self.isPaused = isPaused
        self.admitsLoopback = admitsLoopback
    }

    public func connects(isLoopback: Bool, isLocal: Bool) -> Bool {
        isLoopback ? admitsLoopback : isLocal
    }

    public func access(host: String, isLoopback: Bool, isLocal: Bool) -> ShareAccess {
        guard connects(isLoopback: isLoopback, isLocal: isLocal), allowed.contains(host) else {
            return .refused
        }
        return isPaused ? .paused : .serve
    }
}
