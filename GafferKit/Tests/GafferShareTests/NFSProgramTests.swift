import Foundation
import GafferShare
import Testing

struct NFSProgramTests {
    @Test func theMacReadsAClipFromTheShare() async throws {
        let share = try ShareClient()
        let clip = Data((0..<3000).map { UInt8($0 % 251) })
        try clip.write(to: share.folder.appending(path: "clip.mov"))
        let root = try await share.rootHandle()
        let found = try await share.lookup("clip.mov", in: root)
        let handle = try #require(found.handle)
        let whole = try await share.read(handle)
        #expect(whole.data == clip)
        #expect(whole.eof)
        let middle = try await share.read(handle, offset: 1000, count: 10)
        #expect(middle.data == clip.subdata(in: 1000..<1010))
        #expect(!middle.eof)
        #expect(try await share.lookup("missing.mov", in: root).status == 2)
    }

    @Test func theMacWritesProxiesIntoTheShare() async throws {
        let share = try ShareClient()
        let root = try await share.rootHandle()
        var created = try await share.call(procedure: 9) {
            $0.opaque(root)
            $0.string("Proxies")
            Self.emptyChange(&$0)
        }
        let read1 = try created.uint32()
        #expect(read1 == 0)
        let read2 = try created.bool()
        #expect(read2)
        let folder = try created.opaque()
        var file = try await share.call(procedure: 8) {
            $0.opaque(folder)
            $0.string("proxy.mov")
            $0.uint32(0)
            Self.emptyChange(&$0)
        }
        let read3 = try file.uint32()
        #expect(read3 == 0)
        let read4 = try file.bool()
        #expect(read4)
        let handle = try file.opaque()
        var written = try await share.call(procedure: 7) {
            $0.opaque(handle)
            $0.uint64(0)
            $0.uint32(5)
            $0.uint32(2)
            $0.opaque(Data("hello".utf8))
        }
        let read5 = try written.uint32()
        #expect(read5 == 0)
        let onDisk = try Data(contentsOf: share.folder.appending(path: "Proxies/proxy.mov"))
        #expect(onDisk == Data("hello".utf8))
        #expect(try await share.read(handle).data == Data("hello".utf8))
    }

    @Test func renameKeepsTheHandleAndRemoveForgetsIt() async throws {
        let share = try ShareClient()
        try Data("a".utf8).write(to: share.folder.appending(path: "old.mov"))
        let root = try await share.rootHandle()
        let handle = try #require(try await share.lookup("old.mov", in: root).handle)
        var renamed = try await share.call(procedure: 14) {
            $0.opaque(root)
            $0.string("old.mov")
            $0.opaque(root)
            $0.string("new.mov")
        }
        let read6 = try renamed.uint32()
        #expect(read6 == 0)
        #expect(try await share.read(handle).data == Data("a".utf8))
        #expect(try await share.lookup("old.mov", in: root).status == 2)
        var removed = try await share.call(procedure: 12) {
            $0.opaque(root)
            $0.string("new.mov")
        }
        let read7 = try removed.uint32()
        #expect(read7 == 0)
        #expect(try await share.read(handle).status == 70)
    }

    @Test func theFolderListsItsEntries() async throws {
        let share = try ShareClient()
        for name in ["b.mov", "a.mov"] {
            try Data().write(to: share.folder.appending(path: name))
        }
        let root = try await share.rootHandle()
        var listing = try await share.call(procedure: 17) {
            $0.opaque(root)
            $0.uint64(0)
            $0.fixed(Data(count: 8))
            $0.uint32(8192)
            $0.uint32(65_536)
        }
        let read8 = try listing.uint32()
        #expect(read8 == 0)
        try share.skipPostOp(&listing)
        _ = try listing.fixed(8)
        var names: [String] = []
        while try listing.bool() {
            _ = try listing.uint64()
            names.append(try listing.string())
            _ = try listing.uint64()
            try share.skipPostOp(&listing)
            if try listing.bool() { _ = try listing.opaque() }
        }
        let read9 = try listing.bool()
        #expect(read9)
        #expect(names == [".", "..", "a.mov", "b.mov"])
    }

    @Test func aReadOnlyShareRefusesWrites() async throws {
        let share = try ShareClient(readOnly: true)
        try Data("a".utf8).write(to: share.folder.appending(path: "clip.mov"))
        let root = try await share.rootHandle()
        let handle = try #require(try await share.lookup("clip.mov", in: root).handle)
        var written = try await share.call(procedure: 7) {
            $0.opaque(handle)
            $0.uint64(0)
            $0.uint32(1)
            $0.uint32(2)
            $0.opaque(Data("b".utf8))
        }
        let read10 = try written.uint32()
        #expect(read10 == 30)
        #expect(try Data(contentsOf: share.folder.appending(path: "clip.mov")) == Data("a".utf8))
    }

    @Test func settingTheSizeTruncatesTheFile() async throws {
        let share = try ShareClient()
        try Data("abcdef".utf8).write(to: share.folder.appending(path: "cache.bin"))
        let root = try await share.rootHandle()
        let handle = try #require(try await share.lookup("cache.bin", in: root).handle)
        var changed = try await share.call(procedure: 2) {
            $0.opaque(handle)
            for _ in 0..<3 { $0.bool(false) }
            $0.bool(true)
            $0.uint64(2)
            $0.uint32(0)
            $0.uint32(0)
            $0.bool(false)
        }
        let read11 = try changed.uint32()
        #expect(read11 == 0)
        #expect(try await share.read(handle).data == Data("ab".utf8))
    }

    @Test func pathsCannotEscapeTheShare() async throws {
        let share = try ShareClient()
        let root = try await share.rootHandle()
        #expect(try await share.lookup("a/b", in: root).status == 22)
        let parent = try #require(try await share.lookup("..", in: root).handle)
        #expect(parent == root)
    }

    @Test func handlesSurviveARestartOfTheShare() async throws {
        let folder = FileManager.default.temporaryDirectory
            .appending(path: "GafferShareRestart-\(UUID().uuidString)", directoryHint: .isDirectory)
        try FileManager.default.createDirectory(
            at: folder.appending(path: "Videos"), withIntermediateDirectories: true)
        try Data("clip".utf8).write(to: folder.appending(path: "Videos/clip.mov"))
        let storage = folder.appending(path: "handles.json")
        let first = ShareHandles(root: folder, storage: storage)
        let videos = try await first.child(of: ShareHandles.rootHandle, named: "Videos").handle
        let clip = try await first.child(of: videos, named: "clip.mov").handle
        await first.save()
        let second = ShareHandles(root: folder, storage: storage)
        let path = try await second.path(for: clip)
        #expect(path.hasSuffix("/Videos/clip.mov"))
        let again = try await second.child(of: videos, named: "clip.mov").handle
        #expect(again == clip)
        let fresh = try await second.child(of: videos, named: "other.mov").handle
        #expect(fresh != clip)
    }

    private static func emptyChange(_ writer: inout XDRWriter) {
        for _ in 0..<4 { writer.bool(false) }
        writer.uint32(0)
        writer.uint32(0)
    }
}
