import Foundation
import GafferShare
import Testing

struct ShareSafetyTests {
    private func outside() throws -> URL {
        let folder = FileManager.default.temporaryDirectory
            .appending(path: "GafferShareOutside-\(UUID().uuidString)", directoryHint: .isDirectory)
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        try Data("private".utf8).write(to: folder.appending(path: "secret.txt"))
        return folder
    }

    @Test func aLinkedFolderOutsideTheShareIsRefused() async throws {
        let share = try ShareClient()
        let target = try outside()
        try FileManager.default.createSymbolicLink(
            at: share.folder.appending(path: "out"), withDestinationURL: target)
        let root = try await share.rootHandle()
        let linked = try #require(try await share.lookup("out", in: root).handle)
        let secret = try await share.lookup("secret.txt", in: linked)
        #expect(secret.status == 13)
        #expect(secret.handle == nil)
    }

    @Test func aLinkedFileIsNotFollowed() async throws {
        let share = try ShareClient()
        let target = try outside()
        try FileManager.default.createSymbolicLink(
            at: share.folder.appending(path: "secret.txt"),
            withDestinationURL: target.appending(path: "secret.txt"))
        let root = try await share.rootHandle()
        let handle = try #require(try await share.lookup("secret.txt", in: root).handle)
        let read = try await share.read(handle)
        #expect(read.status != 0)
        #expect(read.data.isEmpty)
    }

    @Test func aNameWithANullByteIsInvalid() async throws {
        let share = try ShareClient()
        let root = try await share.rootHandle()
        let found = try await share.lookup("clip\0.mov", in: root)
        #expect(found.status == 22)
        #expect(found.handle == nil)
    }

    @Test func onlyTheGafferExportCanBeMounted() async throws {
        let share = try ShareClient()
        var reply = try await share.call(program: 100_005, procedure: 1) { $0.string("/") }
        let status = try reply.uint32()
        #expect(status == 2)
    }

    @Test func anOffsetPastTheFileLimitIsInvalid() async throws {
        let share = try ShareClient()
        try Data([1, 2, 3]).write(to: share.folder.appending(path: "clip.mov"))
        let root = try await share.rootHandle()
        let handle = try #require(try await share.lookup("clip.mov", in: root).handle)
        let read = try await share.read(handle, offset: UInt64.max - 1)
        #expect(read.status == 22)
    }

    @Test func aRecordLargerThanTheLimitIsRefused() {
        var assembler = RecordAssembler()
        #expect(throws: XDRError.tooLong) {
            try assembler.add(
                fragment: Data(count: RecordAssembler.defaultLimit + 1), isLast: true)
        }
    }
}
