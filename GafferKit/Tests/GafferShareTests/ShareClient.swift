import Foundation
import GafferShare
import Testing

struct ShareClient {
    let router: ShareRouter
    let folder: URL

    let meter = TransferMeter()

    init(readOnly: Bool = false) throws {
        folder = FileManager.default.temporaryDirectory
            .appending(path: "GafferShare-\(UUID().uuidString)", directoryHint: .isDirectory)
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        router = ShareRouter(root: folder, readOnly: readOnly, meter: meter)
    }

    func call(
        program: UInt32 = 100_003, version: UInt32 = 3, procedure: UInt32,
        access: ShareAccess = .serve, _ build: (inout XDRWriter) -> Void = { _ in }
    ) async throws -> XDRReader {
        var writer = XDRWriter()
        writer.uint32(42)
        writer.uint32(0)
        writer.uint32(2)
        writer.uint32(program)
        writer.uint32(version)
        writer.uint32(procedure)
        writer.uint32(1)
        writer.opaque(Data(count: 20))
        writer.uint32(0)
        writer.opaque(Data())
        build(&writer)
        let reply = try #require(await router.reply(to: writer.data, access: access))
        var reader = XDRReader(reply)
        let read1 = try reader.uint32()
        #expect(read1 == 42)
        let read2 = try reader.uint32()
        #expect(read2 == 1)
        let read3 = try reader.uint32()
        #expect(read3 == 0)
        _ = try reader.uint32()
        _ = try reader.opaque()
        let read4 = try reader.uint32()
        #expect(read4 == 0)
        return reader
    }

    func rootHandle() async throws -> Data {
        var reply = try await call(program: 100_005, procedure: 1) {
            $0.string(MountProgram.exportPath)
        }
        let read5 = try reply.uint32()
        #expect(read5 == 0)
        return try reply.opaque()
    }

    func lookup(_ name: String, in directory: Data) async throws -> (status: UInt32, handle: Data?)
    {
        var reply = try await call(procedure: 3) {
            $0.opaque(directory)
            $0.string(name)
        }
        let status = try reply.uint32()
        return (status, status == 0 ? try reply.opaque() : nil)
    }

    func read(_ handle: Data, offset: UInt64 = 0, count: UInt32 = 1 << 20) async throws -> (
        status: UInt32, data: Data, eof: Bool
    ) {
        var reply = try await call(procedure: 6) {
            $0.opaque(handle)
            $0.uint64(offset)
            $0.uint32(count)
        }
        let status = try reply.uint32()
        guard status == 0 else { return (status, Data(), false) }
        try skipPostOp(&reply)
        _ = try reply.uint32()
        let eof = try reply.bool()
        return (status, try reply.opaque(), eof)
    }

    func skipPostOp(_ reader: inout XDRReader) throws {
        if try reader.bool() { _ = try reader.fixed(84) }
    }
}
