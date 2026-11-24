import Foundation
import GafferShare
import Network
import Testing

struct ShareWireClient {
    let connection: NWConnection

    init(port: UInt16) throws {
        let endpointPort = try #require(NWEndpoint.Port(rawValue: port))
        connection = NWConnection(host: "127.0.0.1", port: endpointPort, using: .tcp)
        connection.start(queue: DispatchQueue(label: "gaffer.share.tests.client"))
    }

    func cancel() {
        connection.cancel()
    }

    func isDropped() async -> Bool {
        send(program: 100_003, procedure: 0) { _ in }
        return await read(exactly: 4) == nil
    }

    func call(
        program: UInt32 = 100_003, procedure: UInt32, _ build: (inout XDRWriter) -> Void = { _ in }
    ) async throws -> XDRReader {
        send(program: program, procedure: procedure, build)
        let header = try #require(await read(exactly: 4))
        let marking = try RecordMarking.header(header)
        let record = try #require(await read(exactly: marking.length))
        var reader = XDRReader(record)
        let xid = try reader.uint32()
        #expect(xid == 7)
        let replyType = try reader.uint32()
        #expect(replyType == 1)
        let replyStatus = try reader.uint32()
        #expect(replyStatus == 0)
        _ = try reader.uint32()
        _ = try reader.opaque()
        let acceptStatus = try reader.uint32()
        #expect(acceptStatus == 0)
        return reader
    }

    private func send(
        program: UInt32, procedure: UInt32, _ build: (inout XDRWriter) -> Void
    ) {
        var writer = XDRWriter()
        writer.uint32(7)
        writer.uint32(0)
        writer.uint32(2)
        writer.uint32(program)
        writer.uint32(3)
        writer.uint32(procedure)
        writer.uint32(0)
        writer.opaque(Data())
        writer.uint32(0)
        writer.opaque(Data())
        build(&writer)
        connection.send(
            content: RecordMarking.frame(writer.data), completion: .contentProcessed { _ in })
    }

    func mount() async throws -> (status: UInt32, handle: Data?) {
        var reply = try await call(program: MountProgram.number, procedure: 1) {
            $0.string(MountProgram.exportPath)
        }
        let status = try reply.uint32()
        return (status, status == 0 ? try reply.opaque() : nil)
    }

    func attributesStatus(_ handle: Data) async throws -> UInt32 {
        var reply = try await call(procedure: 1) { $0.opaque(handle) }
        return try reply.uint32()
    }

    private func read(exactly count: Int) async -> Data? {
        await withCheckedContinuation { continuation in
            connection.receive(minimumIncompleteLength: count, maximumLength: count) {
                data, _, _, _ in
                continuation.resume(returning: data?.count == count ? data : nil)
            }
        }
    }
}

struct ShareEvents {
    private var iterator: AsyncStream<ShareEvent>.Iterator

    init(_ server: ShareServer) {
        iterator = server.events.makeAsyncIterator()
    }

    mutating func next(where matches: (ShareEvent) -> Bool) async -> ShareEvent? {
        while let event = await iterator.next() {
            if matches(event) { return event }
        }
        return nil
    }

    mutating func port() async throws -> UInt16 {
        let ready = await next {
            if case .ready = $0 { return true }
            return false
        }
        guard case .ready(let port)? = ready else {
            Issue.record("The share did not become ready")
            return 0
        }
        return port
    }

    mutating func rejectedAddress() async -> String? {
        let rejected = await next {
            if case .rejected = $0 { return true }
            return false
        }
        guard case .rejected(let address)? = rejected else { return nil }
        return address
    }
}
