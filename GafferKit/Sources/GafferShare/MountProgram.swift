import Foundation
import GafferDomain

public struct MountProgram: Sendable {
    public static let number: UInt32 = 100_005
    public static let version: UInt32 = 3
    public static let exportPath = BridgeConstants.exportPath

    public init() {}

    public func handle(procedure: UInt32, arguments: XDRReader, access: ShareAccess = .serve)
        -> RPCAccept
    {
        var reader = arguments
        var writer = XDRWriter()
        switch (procedure, access) {
        case (0, _), (3, _), (4, _):
            return .success(Data())
        case (1, .refused):
            writer.uint32(NFSStatus.access.rawValue)
        case (1, .paused):
            writer.uint32(NFSStatus.jukebox.rawValue)
        case (1, .serve):
            guard let path = try? reader.string(limit: 1024) else { return .garbageArguments }
            guard path == Self.exportPath || path.isEmpty else {
                writer.uint32(NFSStatus.noEntry.rawValue)
                return .success(writer.data)
            }
            writer.uint32(0)
            writer.opaque(ShareHandles.rootHandle)
            writer.uint32(1)
            writer.uint32(1)
        case (2, _), (5, .refused):
            writer.bool(false)
        case (5, _):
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
