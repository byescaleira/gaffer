import Foundation

extension NFSProgram {
    func read(_ reader: inout XDRReader) async throws(XDRError) -> Data {
        let handle = try Self.handleArgument(&reader)
        let offset = try reader.uint64()
        let count = Int(try reader.uint32())
        var writer = XDRWriter()
        do throws(NFSStatus) {
            let path = try await handles.path(for: handle)
            let result = try FileIO.read(path, offset: offset, count: count)
            meter.addRead(result.data.count)
            writer.uint32(0)
            writer.postOp(FileIO.attributesIfPresent(path))
            writer.uint32(UInt32(result.data.count))
            writer.bool(result.eof)
            writer.opaque(result.data)
        } catch {
            writer.uint32(error.rawValue)
            writer.postOp(nil)
        }
        return writer.data
    }

    func write(_ reader: inout XDRReader) async throws(XDRError) -> Data {
        let handle = try Self.handleArgument(&reader)
        let offset = try reader.uint64()
        _ = try reader.uint32()
        let stable = try reader.uint32()
        let data = try reader.opaque(limit: FileIO.maxTransfer)
        let before = await attributes(of: handle)
        var writer = XDRWriter()
        do throws(NFSStatus) {
            try writable()
            let path = try await handles.path(for: handle)
            let written = try FileIO.write(path, offset: offset, data: data, sync: stable != 0)
            meter.addWritten(written)
            writer.uint32(0)
            writer.wcc(before: before, after: FileIO.attributesIfPresent(path))
            writer.uint32(UInt32(written))
            writer.uint32(stable == 0 ? 0 : 2)
            writer.uint64(verifier)
        } catch {
            writer.uint32(error.rawValue)
            writer.wcc(before: before, after: await attributes(of: handle))
        }
        return writer.data
    }

    func commit(_ reader: inout XDRReader) async throws(XDRError) -> Data {
        let handle = try Self.handleArgument(&reader)
        _ = try reader.uint64()
        _ = try reader.uint32()
        let before = await attributes(of: handle)
        var writer = XDRWriter()
        do throws(NFSStatus) {
            try FileIO.flush(try await handles.path(for: handle))
            writer.uint32(0)
            writer.wcc(before: before, after: await attributes(of: handle))
            writer.uint64(verifier)
        } catch {
            writer.uint32(error.rawValue)
            writer.wcc(before: before, after: await attributes(of: handle))
        }
        return writer.data
    }

    func create(_ reader: inout XDRReader) async throws(XDRError) -> Data {
        let directory = try Self.handleArgument(&reader)
        let name = try reader.string(limit: 1024)
        let mode = try reader.uint32()
        var change = AttributeChange()
        if mode == 2 {
            _ = try reader.fixed(8)
        } else {
            change = try AttributeChange.decode(&reader)
        }
        return await made(in: directory, named: name) { path throws(NFSStatus) in
            do throws(NFSStatus) {
                try FileIO.create(path, mode: change.mode ?? 0o644, exclusive: mode != 0)
            } catch .exists where mode == 2 {
                return
            }
            change.mode = nil
            try FileIO.apply(change, to: path)
        }
    }

    func makeDirectory(_ reader: inout XDRReader) async throws(XDRError) -> Data {
        let directory = try Self.handleArgument(&reader)
        let name = try reader.string(limit: 1024)
        let change = try AttributeChange.decode(&reader)
        return await made(in: directory, named: name) { path throws(NFSStatus) in
            try FileIO.makeDirectory(path, mode: change.mode ?? 0o755)
        }
    }

    func remove(_ reader: inout XDRReader, directory isDirectory: Bool) async throws(XDRError)
        -> Data
    {
        let directory = try Self.handleArgument(&reader)
        let name = try reader.string(limit: 1024)
        let before = await attributes(of: directory)
        var writer = XDRWriter()
        do throws(NFSStatus) {
            try writable()
            let child = try await handles.child(of: directory, named: name)
            if isDirectory {
                try FileIO.removeDirectory(child.path)
            } else {
                try FileIO.remove(child.path)
            }
            await handles.removed(child.path)
            writer.uint32(0)
        } catch {
            writer.uint32(error.rawValue)
        }
        writer.wcc(before: before, after: await attributes(of: directory))
        return writer.data
    }

    func rename(_ reader: inout XDRReader) async throws(XDRError) -> Data {
        let source = try Self.handleArgument(&reader)
        let name = try reader.string(limit: 1024)
        let target = try Self.handleArgument(&reader)
        let newName = try reader.string(limit: 1024)
        let sourceBefore = await attributes(of: source)
        let targetBefore = await attributes(of: target)
        var writer = XDRWriter()
        do throws(NFSStatus) {
            try writable()
            let paths = try await handles.renamed(from: source, name, to: target, newName)
            try FileIO.rename(paths.source, to: paths.destination)
            await handles.moved(from: paths.source, to: paths.destination)
            writer.uint32(0)
        } catch {
            writer.uint32(error.rawValue)
        }
        writer.wcc(before: sourceBefore, after: await attributes(of: source))
        writer.wcc(before: targetBefore, after: await attributes(of: target))
        return writer.data
    }

    private func made(
        in directory: Data, named name: String,
        _ make: (String) throws(NFSStatus) -> Void
    ) async -> Data {
        let before = await attributes(of: directory)
        var writer = XDRWriter()
        do throws(NFSStatus) {
            try writable()
            let child = try await handles.child(of: directory, named: name)
            try make(child.path)
            writer.uint32(0)
            writer.bool(true)
            writer.opaque(child.handle)
            writer.postOp(FileIO.attributesIfPresent(child.path))
        } catch {
            writer.uint32(error.rawValue)
        }
        writer.wcc(before: before, after: await attributes(of: directory))
        return writer.data
    }
}
