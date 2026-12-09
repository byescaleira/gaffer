import Foundation

public enum RecordMarking {
    public static let lastFragment: UInt32 = 0x8000_0000

    public static func frame(_ payload: Data) -> Data {
        var writer = XDRWriter()
        writer.uint32(lastFragment | UInt32(payload.count))
        return writer.data + payload
    }

    public static func header(_ data: Data) throws(XDRError) -> (length: Int, isLast: Bool) {
        var reader = XDRReader(data)
        let value = try reader.uint32()
        return (Int(value & ~lastFragment), value & lastFragment != 0)
    }
}

public struct RPCCall: Sendable {
    public let xid: UInt32
    public let program: UInt32
    public let version: UInt32
    public let procedure: UInt32
    public let machineName: String?
    public let arguments: XDRReader

    public init(_ data: Data) throws(XDRError) {
        var reader = XDRReader(data)
        xid = try reader.uint32()
        guard try reader.uint32() == 0, try reader.uint32() == 2 else { throw .truncated }
        program = try reader.uint32()
        version = try reader.uint32()
        procedure = try reader.uint32()
        let flavor = try reader.uint32()
        let credential = try reader.opaque(limit: 400)
        machineName = flavor == Self.authSys ? Self.machineName(in: credential) : nil
        _ = try reader.uint32()
        _ = try reader.opaque(limit: 400)
        arguments = reader
    }

    static let authSys: UInt32 = 1

    private static func machineName(in credential: Data) -> String? {
        var body = XDRReader(credential)
        guard (try? body.uint32()) != nil, let name = try? body.string(limit: 255) else {
            return nil
        }
        let trimmed = name.trimmingCharacters(in: .whitespacesAndNewlines)
        return trimmed.isEmpty ? nil : trimmed
    }
}

public enum RPCAccept: Sendable, Equatable {
    case success(Data)
    case programUnavailable
    case programMismatch(low: UInt32, high: UInt32)
    case procedureUnavailable
    case garbageArguments
}

public enum RPCReply {
    public static func encode(xid: UInt32, _ accept: RPCAccept) -> Data {
        var writer = XDRWriter()
        writer.uint32(xid)
        writer.uint32(1)
        writer.uint32(0)
        writer.uint32(0)
        writer.opaque(Data())
        switch accept {
        case .success(let body):
            writer.uint32(0)
            return writer.data + body
        case .programUnavailable:
            writer.uint32(1)
        case .programMismatch(let low, let high):
            writer.uint32(2)
            writer.uint32(low)
            writer.uint32(high)
        case .procedureUnavailable:
            writer.uint32(3)
        case .garbageArguments:
            writer.uint32(4)
        }
        return writer.data
    }
}

public struct RecordAssembler: Sendable {
    private var pending = Data()
    private let limit: Int

    public static let defaultLimit = 4 << 20

    public init(limit: Int = defaultLimit) {
        self.limit = limit
    }

    public mutating func add(fragment: Data, isLast: Bool) throws(XDRError) -> Data? {
        pending.append(fragment)
        guard pending.count <= limit else { throw .tooLong }
        guard isLast else { return nil }
        defer { pending = Data() }
        return pending
    }
}
