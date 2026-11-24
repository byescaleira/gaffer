import Foundation
import GafferDomain

public struct MountProgram: Sendable {
    public static let number: UInt32 = 100_005
    public static let version: UInt32 = 3
    public static let exportPath = BridgeConstants.exportPath

    public init() {}

    public func handle(procedure: UInt32, arguments: XDRReader) -> RPCAccept {
        var reader = arguments
        var writer = XDRWriter()
        switch procedure {
        case 0, 3, 4:
            return .success(Data())
        case 1:
            guard let path = try? reader.string(limit: 1024) else { return .garbageArguments }
            guard path == Self.exportPath || path.isEmpty else {
                writer.uint32(NFSStatus.noEntry.rawValue)
                return .success(writer.data)
            }
            writer.uint32(0)
            writer.opaque(ShareHandles.rootHandle)
            writer.uint32(1)
            writer.uint32(1)
        case 2:
            writer.bool(false)
        case 5:
            writer.bool(true)
            writer.string(Self.exportPath)
            writer.bool(false)
            writer.bool(false)
        default:
            return .procedureUnavailable
        }
        return .success(writer.data)
    }
}
