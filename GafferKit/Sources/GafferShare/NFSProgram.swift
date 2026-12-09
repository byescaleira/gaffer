import Foundation

public struct NFSProgram: Sendable {
    public static let number: UInt32 = 100_003
    public static let version: UInt32 = 3

    let handles: ShareHandles
    let readOnly: Bool
    let verifier: UInt64
    let meter: TransferMeter

    public init(
        handles: ShareHandles, readOnly: Bool,
        verifier: UInt64 = UInt64(Date.now.timeIntervalSince1970),
        meter: TransferMeter = TransferMeter()
    ) {
        self.handles = handles
        self.readOnly = readOnly
        self.verifier = verifier
        self.meter = meter
    }

    public static func refusal(_ status: NFSStatus, procedure: UInt32) -> RPCAccept {
        let emptyAttributes: Int
        switch procedure {
        case 0: return .success(Data())
        case 1: emptyAttributes = 0
        case 3, 4, 5, 6, 16, 17, 18, 19, 20: emptyAttributes = 1
        case 2, 7, 8, 9, 10, 11, 12, 13, 21: emptyAttributes = 2
        case 15: emptyAttributes = 3
        case 14: emptyAttributes = 4
        default: return .procedureUnavailable
        }
        var writer = XDRWriter()
        writer.uint32(status.rawValue)
        for _ in 0..<emptyAttributes { writer.bool(false) }
        return .success(writer.data)
    }

    public func handle(procedure: UInt32, arguments: XDRReader) async -> RPCAccept {
        var reader = arguments
        do {
            guard let body = try await dispatch(procedure, &reader) else {
                return .procedureUnavailable
            }
            return .success(body)
        } catch {
            return .garbageArguments
        }
    }

    private func dispatch(_ procedure: UInt32, _ reader: inout XDRReader) async throws(XDRError)
        -> Data?
    {
        switch procedure {
        case 0: Data()
        case 1: try await getAttributes(&reader)
        case 2: try await setAttributes(&reader)
        case 3: try await lookup(&reader)
        case 4: try await access(&reader)
        case 5: unsupported(attributes: true, wcc: false)
        case 6: try await read(&reader)
        case 7: try await write(&reader)
        case 8: try await create(&reader)
        case 9: try await makeDirectory(&reader)
        case 10, 11: unsupported(attributes: false, wcc: true)
        case 12: try await remove(&reader, directory: false)
        case 13: try await remove(&reader, directory: true)
        case 14: try await rename(&reader)
        case 15: unsupported(attributes: true, wcc: true)
        case 16: try await readDirectory(&reader, plus: false)
        case 17: try await readDirectory(&reader, plus: true)
        case 18: try await fileSystemStatus(&reader)
        case 19: try await fileSystemInfo(&reader)
        case 20: try await pathConfiguration(&reader)
        case 21: try await commit(&reader)
        default: nil
        }
    }

    static func handleArgument(_ reader: inout XDRReader) throws(XDRError) -> Data {
        try reader.opaque(limit: 64)
    }

    func attributes(of handle: Data) async -> NFSAttributes? {
        guard let path = try? await handles.path(for: handle) else { return nil }
        return FileIO.attributesIfPresent(path)
    }

    func writable() throws(NFSStatus) {
        if readOnly { throw .readOnly }
    }

    private func unsupported(attributes: Bool, wcc: Bool) -> Data {
        var writer = XDRWriter()
        writer.uint32(NFSStatus.notSupported.rawValue)
        if attributes { writer.postOp(nil) }
        if wcc { writer.wcc(before: nil, after: nil) }
        return writer.data
    }

    private func getAttributes(_ reader: inout XDRReader) async throws(XDRError) -> Data {
        let handle = try Self.handleArgument(&reader)
        var writer = XDRWriter()
        do throws(NFSStatus) {
            let attributes = try FileIO.attributes(try await handles.path(for: handle))
            writer.uint32(0)
            attributes.encode(into: &writer)
        } catch {
            writer.uint32(error.rawValue)
        }
        return writer.data
    }

    private func setAttributes(_ reader: inout XDRReader) async throws(XDRError) -> Data {
        let handle = try Self.handleArgument(&reader)
        let change = try AttributeChange.decode(&reader)
        let guardTime = try reader.bool() ? try NFSTime.decode(&reader) : nil
        let before = await attributes(of: handle)
        var writer = XDRWriter()
        do throws(NFSStatus) {
            try writable()
            let path = try await handles.path(for: handle)
            if let guardTime, before?.changed != guardTime { throw .notSynchronized }
            try FileIO.apply(change, to: path)
            writer.uint32(0)
        } catch {
            writer.uint32(error.rawValue)
        }
        writer.wcc(before: before, after: await attributes(of: handle))
        return writer.data
    }

    private func lookup(_ reader: inout XDRReader) async throws(XDRError) -> Data {
        let directory = try Self.handleArgument(&reader)
        let name = try reader.string(limit: 1024)
        var writer = XDRWriter()
        do throws(NFSStatus) {
            let child = try await handles.child(of: directory, named: name)
            guard let attributes = FileIO.attributesIfPresent(child.path) else {
                await handles.removed(child.path)
                throw .noEntry
            }
            writer.uint32(0)
            writer.opaque(child.handle)
            writer.postOp(attributes)
        } catch {
            writer.uint32(error.rawValue)
        }
        writer.postOp(await attributes(of: directory))
        return writer.data
    }

    private func access(_ reader: inout XDRReader) async throws(XDRError) -> Data {
        let handle = try Self.handleArgument(&reader)
        let requested = try reader.uint32()
        var writer = XDRWriter()
        guard let attributes = await attributes(of: handle) else {
            writer.uint32(NFSStatus.stale.rawValue)
            writer.postOp(nil)
            return writer.data
        }
        writer.uint32(0)
        writer.postOp(attributes)
        writer.uint32(requested & (readOnly ? 0x23 : 0x3F))
        return writer.data
    }
}
