#if os(macOS)
    import Foundation
    import GafferDomain
    import Testing

    @testable import FeatureBridgeMac

    struct MountCommandTests {
        @Test func mountsWithTheExactNFSArguments() {
            let command = ShellCommand.mount(
                host: "172.20.10.1", port: 2049, exportPath: "/gaffer",
                at: URL(filePath: "/tmp/home/GafferSSD", directoryHint: .isDirectory))
            #expect(command.executable == "/sbin/mount_nfs")
            #expect(
                command.arguments == [
                    "-o",
                    "vers=3,tcp,nolocks,locallocks,rsize=1048576,wsize=1048576,port=2049,mountport=2049",
                    "172.20.10.1:/gaffer",
                    "/tmp/home/GafferSSD",
                ])
        }

        @Test func unmountsWithUmount() {
            let mount = URL(filePath: "/tmp/home/GafferSSD")
            #expect(
                ShellCommand.unmount(mount, force: false)
                    == ShellCommand(executable: "/sbin/umount", arguments: ["/tmp/home/GafferSSD"]))
            #expect(
                ShellCommand.unmount(mount, force: true).arguments == ["-f", "/tmp/home/GafferSSD"])
        }

        @Test func acceptsOnlyARealIPv4Host() {
            #expect(BridgeHost.isAcceptable("172.20.10.1"))
            #expect(BridgeHost.isAcceptable("192.168.1.37"))
            #expect(!BridgeHost.isAcceptable("127.0.0.1"))
            #expect(!BridgeHost.isAcceptable("0.0.0.0"))
            #expect(!BridgeHost.isAcceptable("fe80::1"))
            #expect(!BridgeHost.isAcceptable("172.20.10"))
            #expect(!BridgeHost.isAcceptable(""))
            #expect(BridgeHost.sanitized("169.254.10.2%en0") == "169.254.10.2")
        }
    }

    struct MacDiskChangeTests {
        @Test func nothingChangedReadsZero() {
            #expect(MacDiskChange.change(baseline: 200_000_000_000, current: 200_000_000_000) == 0)
        }

        @Test func systemNoiseWithinFiftyMegabytesReadsZero() {
            #expect(MacDiskChange.change(baseline: 200_000_000_000, current: 199_950_000_000) == 0)
            #expect(MacDiskChange.change(baseline: 200_000_000_000, current: 200_050_000_000) == 0)
        }

        @Test func realChangesShowUp() {
            #expect(
                MacDiskChange.change(baseline: 200_000_000_000, current: 199_900_000_000)
                    == 100_000_000)
            #expect(
                MacDiskChange.change(baseline: 200_000_000_000, current: 200_060_000_001)
                    == -60_000_001)
        }

        @MainActor
        @Test func theSealComparesTheMacDiskSinceTheMount() async throws {
            let volume = FakeVolume()
            let mountPoint = try BridgeFixture.temporaryFolder().appending(path: "GafferSSD")
            let link = FakeLink { message in
                guard case .hello = message else { return [] }
                return [
                    .code(iPhoneName: "iPhone 17 Pro", iPhoneHalf: "half"),
                    .allowed(sharePort: 2049, exportPath: "/gaffer"),
                ]
            }
            let model = MacBridgeModel(
                network: FakeNetwork { _ in link }, runner: volume, inspector: volume,
                probe: volume, workspace: FakeWorkspace(), defaults: BridgeFixture.defaults(),
                mountPoint: mountPoint, macName: "Mac", timing: BridgeFixture.timing)
            model.pair(BridgeFixture.iPhone)
            #expect(await BridgeFixture.waitUntil { model.isMounted })
            volume.systemAvailable -= 20_000_000
            await model.refresh()
            #expect(model.macDiskChange == 0)
            #expect(model.macDiskText == "0 bytes")
            #expect(model.macDiskIsUnchanged)
            volume.systemAvailable -= 480_000_000
            await model.refresh()
            #expect(model.macDiskChange == 500_000_000)
            #expect(!model.macDiskIsUnchanged)
            #expect(
                model.space == VolumeSpace(total: 1_000_000_000_000, available: 412_000_000_000))
            await model.disconnect()
        }
    }

    struct TakeCatalogTests {
        @Test func groupsTheTakesByReelNewestFirst() throws {
            let root = try BridgeFixture.temporaryFolder()
            let manager = FileManager.default
            for (reel, clip) in [(1, 1), (1, 2), (2, 1)] {
                let sidecar = BridgeFixture.sidecar(reel: reel, clip: clip)
                let folder = root.appending(path: sidecar.reel)
                try manager.createDirectory(at: folder, withIntermediateDirectories: true)
                try sidecar.encoded().write(to: folder.appending(path: "\(sidecar.clip).json"))
            }
            try Data(count: 2048).write(to: root.appending(path: "A001/A001_C002.mov"))
            try Data("not a take".utf8).write(to: root.appending(path: "A001/notes.json"))
            let resolve = root.appending(path: "Resolve")
            try manager.createDirectory(at: resolve, withIntermediateDirectories: true)
            try BridgeFixture.sidecar(reel: 9, clip: 9).encoded()
                .write(to: resolve.appending(path: "A009_C009.json"))

            let reels = TakeCatalog.load(from: root)

            #expect(reels.map(\.reel) == ["A002", "A001"])
            #expect(reels[1].takes.map(\.sidecar.clip) == ["A001_C002", "A001_C001"])
            #expect(reels[1].takes[0].sizeBytes == 2048)
            #expect(reels[1].takes[1].movie == nil)
            #expect(reels[1].totalBytes == 2048)
        }

        @MainActor
        @Test func describesATakeFromItsSidecar() {
            let take = TakeSummary(
                sidecar: BridgeFixture.sidecar(reel: 2, clip: 4, seconds: 62), movie: nil,
                sizeBytes: nil)
            let model = MacBridgeModel(
                network: FakeNetwork { _ in nil }, runner: FakeVolume(), inspector: FakeVolume(),
                probe: FakeVolume(), workspace: FakeWorkspace(),
                defaults: BridgeFixture.defaults(), macName: "Mac")
            #expect(model.takeDetail(take) == "1/50 · ISO 800 · 3200 K · 25 fps")
            #expect(model.takeDuration(take) == "1:02")
            let other = TakeSummary(
                sidecar: BridgeFixture.sidecar(reel: 2, clip: 5), movie: nil, sizeBytes: 3_000_000)
            let reel = ReelGroup(reel: "A002", takes: [other, take])
            #expect(model.reelTitle(reel) == "A002 · 2 takes · 3 MB")
        }
    }

    struct ResolvePreparerTests {
        @Test func createsTheFiveFoldersAndTheReadmeWithoutDeleting() throws {
            let mount = try BridgeFixture.temporaryFolder()
            let manager = FileManager.default
            let cache = mount.appending(path: "Resolve/Cache")
            try manager.createDirectory(at: cache, withIntermediateDirectories: true)
            let kept = cache.appending(path: "keep.dat")
            try Data("render".utf8).write(to: kept)
            let take = mount.appending(path: "A001_C001.mov")
            try Data("take".utf8).write(to: take)

            let folders = try ResolvePreparer.prepare(mount: mount)
            _ = try ResolvePreparer.prepare(mount: mount)

            #expect(
                folders.map(\.lastPathComponent) == [
                    "Cache", "Gallery", "Proxies", "Renders", "Backups",
                ])
            #expect(ResolvePreparer.isPrepared(mount: mount))
            #expect(try String(contentsOf: kept, encoding: .utf8) == "render")
            #expect(try String(contentsOf: take, encoding: .utf8) == "take")
            let readme = mount.appending(path: "Resolve/README.txt")
            #expect(
                try String(contentsOf: readme, encoding: .utf8)
                    == ResolveLayout.settingsText(mount: mount))
        }

        @MainActor
        @Test func copiesTheSameSettingsTheReadmeHas() throws {
            let workspace = FakeWorkspace()
            let mount = try BridgeFixture.temporaryFolder()
            let model = MacBridgeModel(
                network: FakeNetwork { _ in nil }, runner: FakeVolume(), inspector: FakeVolume(),
                probe: FakeVolume(), workspace: workspace, defaults: BridgeFixture.defaults(),
                mountPoint: mount, macName: "Mac")
            model.copySettings()
            #expect(workspace.copied == [ResolveLayout.settingsText(mount: mount)])
            #expect(model.resolveSettings.count == 5)
            #expect(
                model.resolveSettings.allSatisfy {
                    $0.path.hasPrefix(mount.plainPath + "/Resolve/")
                })
        }
    }

    struct ControlLineBufferTests {
        @Test func splitsMessagesAcrossChunks() throws {
            var buffer = ControlLineBuffer()
            let hello = try ControlMessage.declined.encoded() + ControlMessage.bye.encoded()
            let first = try buffer.append(hello.prefix(5))
            let rest = try buffer.append(hello.dropFirst(5))
            #expect(first.isEmpty)
            #expect(rest == [.declined, .bye])
        }

        @Test func refusesAnEndlessLine() {
            var buffer = ControlLineBuffer()
            #expect(throws: ControlLineBuffer.Failure.lineTooLong) {
                try buffer.append(Data(count: ControlLineBuffer.maximumLineLength + 1))
            }
        }
    }
#endif
