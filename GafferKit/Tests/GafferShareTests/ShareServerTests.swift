import Foundation
import GafferShare
import Testing

@Suite(.serialized, .timeLimit(.minutes(1)))
struct ShareServerTests {
    private func folder() throws -> URL {
        let folder = FileManager.default.temporaryDirectory
            .appending(path: "GafferShareServer-\(UUID().uuidString)", directoryHint: .isDirectory)
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        return folder
    }

    private func server() -> ShareServer {
        ShareServer(port: 0, handleStorage: nil, admitsLoopback: true)
    }

    @Test func anAddressOutsideTheAllowedSetIsRefusedAndReported() async throws {
        let server = server()
        var events = ShareEvents(server)
        await server.start(root: try folder(), allowed: ["192.168.1.20"])
        let client = try ShareWireClient(port: try await events.port())
        let refused = try await client.mount()
        #expect(refused.status == 13)
        #expect(refused.handle == nil)
        let address = try #require(await events.rejectedAddress())
        #expect(!address.isEmpty)
        var lookup = try await client.call(procedure: 3) {
            $0.opaque(Data(count: 8))
            $0.string("clip.mov")
        }
        let status = try lookup.uint32()
        #expect(status == 13)
        client.cancel()
        await server.stop()
    }

    @Test func setAllowedTakesEffectOnTheNextCall() async throws {
        let server = server()
        var events = ShareEvents(server)
        await server.start(root: try folder(), allowed: [])
        let client = try ShareWireClient(port: try await events.port())
        #expect(try await client.mount().status == 13)
        let address = try #require(await events.rejectedAddress())
        server.setAllowed([address])
        #expect(server.allowed == [address])
        let mounted = try await client.mount()
        #expect(mounted.status == 0)
        let root = try #require(mounted.handle)
        #expect(try await client.attributesStatus(root) == 0)
        let connected = await events.next {
            if case .connected = $0 { return true }
            return false
        }
        #expect(connected == .connected(address: address, name: nil))
        server.setAllowed([])
        #expect(try await client.attributesStatus(root) == 13)
        #expect(await events.rejectedAddress() == address)
        client.cancel()
        await server.stop()
    }

    @Test func aPausedShareAnswersJukeboxAndResumes() async throws {
        let root = try folder()
        try Data("take".utf8).write(to: root.appending(path: "clip.mov"))
        let server = server()
        var events = ShareEvents(server)
        await server.start(root: root, allowed: [])
        let client = try ShareWireClient(port: try await events.port())
        _ = try await client.mount()
        server.setAllowed([try #require(await events.rejectedAddress())])
        let handle = try #require(try await client.mount().handle)
        server.pause()
        #expect(server.isPaused)
        #expect(try await client.attributesStatus(handle) == 10_008)
        #expect(try await client.mount().status == 10_008)
        _ = try await client.call(procedure: 0)
        server.resume()
        #expect(!server.isPaused)
        #expect(try await client.attributesStatus(handle) == 0)
        client.cancel()
        await server.stop()
    }

    @Test func aLoopbackPeerIsDroppedWhenTheShareDoesNotAdmitIt() async throws {
        let server = ShareServer(port: 0, handleStorage: nil)
        var events = ShareEvents(server)
        await server.start(root: try folder(), allowed: ["127.0.0.1"])
        let client = try ShareWireClient(port: try await events.port())
        #expect(await client.isDropped())
        #expect(await events.rejectedAddress() != nil)
        client.cancel()
        await server.stop()
    }
}

struct SharePauseTests {
    @Test func aPausedCallNeverTouchesTheDisk() async throws {
        let share = try ShareClient()
        try Data("take".utf8).write(to: share.folder.appending(path: "clip.mov"))
        let root = try await share.rootHandle()
        let handle = try #require(try await share.lookup("clip.mov", in: root).handle)
        var written = try await share.call(procedure: 7, access: .paused) {
            $0.opaque(handle)
            $0.uint64(0)
            $0.uint32(5)
            $0.uint32(2)
            $0.opaque(Data("proxy".utf8))
        }
        #expect(try written.uint32() == 10_008)
        #expect(try !written.bool())
        #expect(try !written.bool())
        #expect(written.remaining == 0)
        var created = try await share.call(procedure: 8, access: .paused) {
            $0.opaque(root)
            $0.string("new.mov")
            $0.uint32(0)
        }
        #expect(try created.uint32() == 10_008)
        let onDisk = try Data(contentsOf: share.folder.appending(path: "clip.mov"))
        #expect(onDisk == Data("take".utf8))
        #expect(
            !FileManager.default.fileExists(atPath: share.folder.appending(path: "new.mov").path))
        #expect(share.meter.bytesWritten == 0)
    }

    @Test(arguments: [(UInt32(1), 0), (3, 1), (6, 1), (7, 2), (14, 4), (15, 3), (17, 1), (21, 2)])
    func everyRefusalCarriesEmptyAttributes(procedure: UInt32, emptyAttributes: Int) throws {
        for status in [NFSStatus.jukebox, .access] {
            guard case .success(let body) = NFSProgram.refusal(status, procedure: procedure)
            else {
                Issue.record("Procedure \(procedure) has no refusal")
                continue
            }
            var reader = XDRReader(body)
            #expect(try reader.uint32() == status.rawValue)
            for _ in 0..<emptyAttributes { #expect(try !reader.bool()) }
            #expect(reader.remaining == 0)
        }
        #expect(NFSProgram.refusal(.jukebox, procedure: 0) == .success(Data()))
        #expect(NFSProgram.refusal(.jukebox, procedure: 22) == .procedureUnavailable)
    }

    @Test func aRefusedMacCannotMountOrListTheExport() async throws {
        let share = try ShareClient()
        var mounted = try await share.call(program: 100_005, procedure: 1, access: .refused) {
            $0.string(MountProgram.exportPath)
        }
        #expect(try mounted.uint32() == 13)
        #expect(mounted.remaining == 0)
        var exports = try await share.call(program: 100_005, procedure: 5, access: .refused)
        #expect(try !exports.bool())
        let root = try await share.rootHandle()
        var lookup = try await share.call(procedure: 3, access: .refused) {
            $0.opaque(root)
            $0.string("clip.mov")
        }
        #expect(try lookup.uint32() == 13)
    }

    @Test func theMeterCountsBytesReadAndWrittenOnTheDisk() async throws {
        let share = try ShareClient()
        try Data(count: 3000).write(to: share.folder.appending(path: "clip.mov"))
        let root = try await share.rootHandle()
        let handle = try #require(try await share.lookup("clip.mov", in: root).handle)
        _ = try await share.read(handle)
        var written = try await share.call(procedure: 7) {
            $0.opaque(handle)
            $0.uint64(0)
            $0.uint32(5)
            $0.uint32(2)
            $0.opaque(Data("proxy".utf8))
        }
        #expect(try written.uint32() == 0)
        #expect(share.meter.bytesRead == 3000)
        #expect(share.meter.bytesWritten == 5)
    }
}
