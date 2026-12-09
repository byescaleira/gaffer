import Foundation

extension NFSProgram {
    func readDirectory(_ reader: inout XDRReader, plus: Bool) async throws(XDRError) -> Data {
        let directory = try Self.handleArgument(&reader)
        let cookie = try reader.uint64()
        _ = try reader.fixed(8)
        if plus { _ = try reader.uint32() }
        let budget = Int(try reader.uint32())
        let directoryAttributes = await attributes(of: directory)
        var writer = XDRWriter()
        do throws(NFSStatus) {
            let path = try await handles.path(for: directory)
            let names = [".", ".."] + (try FileIO.names(in: path))
            var entries = XDRWriter()
            var index = Int(min(cookie, UInt64(names.count)))
            let overhead = 128
            while index < names.count {
                guard
                    let entry = await entry(
                        names[index], cookie: index + 1, in: directory, plus: plus)
                else {
                    index += 1
                    continue
                }
                guard overhead + entries.data.count + entry.data.count <= budget else { break }
                entries.append(entry)
                index += 1
            }
            if index < names.count, entries.data.isEmpty { throw .tooSmall }
            writer.uint32(0)
            writer.postOp(directoryAttributes)
            writer.uint64(0)
            writer.append(entries)
            writer.bool(false)
            writer.bool(index >= names.count)
        } catch {
            writer.uint32(error.rawValue)
            writer.postOp(directoryAttributes)
        }
        return writer.data
    }

    private func entry(_ name: String, cookie: Int, in directory: Data, plus: Bool) async
        -> XDRWriter?
    {
        guard let child = try? await handles.child(of: directory, named: name),
            let attributes = FileIO.attributesIfPresent(child.path)
        else { return nil }
        var writer = XDRWriter()
        writer.bool(true)
        writer.uint64(attributes.fileID)
        writer.string(name)
        writer.uint64(UInt64(cookie))
        if plus {
            writer.postOp(attributes)
            writer.bool(true)
            writer.opaque(child.handle)
        }
        return writer
    }

    func fileSystemStatus(_ reader: inout XDRReader) async throws(XDRError) -> Data {
        let handle = try Self.handleArgument(&reader)
        var writer = XDRWriter()
        do throws(NFSStatus) {
            let path = try await handles.path(for: handle)
            let space = try FileIO.space(path)
            writer.uint32(0)
            writer.postOp(FileIO.attributesIfPresent(path))
            writer.uint64(space.totalBytes)
            writer.uint64(space.freeBytes)
            writer.uint64(space.availableBytes)
            writer.uint64(space.totalFiles)
            writer.uint64(space.freeFiles)
            writer.uint64(space.freeFiles)
            writer.uint32(0)
        } catch {
            writer.uint32(error.rawValue)
            writer.postOp(nil)
        }
        return writer.data
    }

    func fileSystemInfo(_ reader: inout XDRReader) async throws(XDRError) -> Data {
        let handle = try Self.handleArgument(&reader)
        var writer = XDRWriter()
        writer.uint32(0)
        writer.postOp(await attributes(of: handle))
        let transfer = UInt32(FileIO.maxTransfer)
        for value in [transfer, transfer, 4096, transfer, transfer, 4096, 65_536] {
            writer.uint32(value)
        }
        writer.uint64(UInt64(Int64.max))
        writer.uint32(0)
        writer.uint32(1)
        writer.uint32(0x18)
        return writer.data
    }

    func pathConfiguration(_ reader: inout XDRReader) async throws(XDRError) -> Data {
        let handle = try Self.handleArgument(&reader)
        var writer = XDRWriter()
        writer.uint32(0)
        writer.postOp(await attributes(of: handle))
        writer.uint32(1)
        writer.uint32(255)
        writer.bool(true)
        writer.bool(true)
        writer.bool(!FileIO.isCaseSensitive(handles.root))
        writer.bool(true)
        return writer.data
    }
}
