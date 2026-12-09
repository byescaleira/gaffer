#if os(macOS)
    import Foundation
    import GafferDomain
    import Testing

    @testable import FeatureBridgeMac

    @MainActor
    struct MacBridgePairingTests {
        let volume = FakeVolume()
        let workspace = FakeWorkspace()
        let defaults = BridgeFixture.defaults()
        let mountPoint: URL

        init() throws {
            mountPoint = try BridgeFixture.temporaryFolder().appending(path: "GafferSSD")
        }

        func model(_ network: FakeNetwork) -> MacBridgeModel {
            MacBridgeModel(
                network: network, runner: volume, inspector: volume, probe: volume,
                workspace: workspace, defaults: defaults, mountPoint: mountPoint,
                macName: "MacBook Pro", timing: BridgeFixture.timing)
        }

        nonisolated static func answeringCode(then follow: [ControlMessage]) -> FakeLink {
            FakeLink { message in
                guard case .hello = message else { return [] }
                return [.code(iPhoneName: "iPhone 17 Pro", iPhoneHalf: "phone-half")] + follow
            }
        }

        @Test func helloThenCodeShowsTheSameCodeAsTheIPhone() async throws {
            let link = Self.answeringCode(then: [])
            let model = model(FakeNetwork { _ in link })
            model.pair(BridgeFixture.iPhone)
            #expect(await BridgeFixture.waitUntil { model.displayCode.count == 7 })
            let hello = try #require(link.sent.first)
            guard case .hello(let macID, let macName, let macHalf) = hello else {
                Issue.record("The Mac must open with hello")
                return
            }
            #expect(macID == defaults.string(forKey: "bridge.macID"))
            #expect(macName == "MacBook Pro")
            let code = PairingCode.code(iPhoneHalf: "phone-half", macHalf: macHalf)
            guard case .pairing(let prompt) = model.phase else {
                Issue.record("Expected the pairing phase")
                return
            }
            #expect(prompt.code == code)
            #expect(prompt.iPhoneName == "iPhone 17 Pro")
            #expect(model.displayCode == "\(code.prefix(3)) \(code.suffix(3))")
            #expect(model.spokenCode == code.map(String.init).joined(separator: " "))
        }

        @Test func allowedMountsTheSSDAndRemembersTheIPhone() async throws {
            let link = Self.answeringCode(then: [
                .allowed(sharePort: 2049, exportPath: "/gaffer")
            ])
            let model = model(FakeNetwork { _ in link })
            model.pair(BridgeFixture.iPhone)
            #expect(await BridgeFixture.waitUntil { model.isMounted })
            let mount = try #require(
                volume.commands.first { $0.executable == ShellCommand.mountNFS })
            #expect(
                mount
                    == .mount(
                        host: "172.20.10.1", port: 2049, exportPath: "/gaffer", at: mountPoint))
            #expect(FileManager.default.fileExists(atPath: mountPoint.path(percentEncoded: false)))
            #expect(model.paired?.id == BridgeFixture.iPhone.id)
            #expect(defaults.data(forKey: "bridge.pairedIPhone") != nil)
            #expect(model.notice == nil)
            await model.disconnect()
        }

        @Test func declinedLeavesTheSSDAlone() async throws {
            let link = Self.answeringCode(then: [.declined])
            let model = model(FakeNetwork { _ in link })
            model.pair(BridgeFixture.iPhone)
            #expect(await BridgeFixture.waitUntil { model.notice != nil })
            #expect(model.phase == .idle)
            #expect(model.notice == .declined("iPhone 17 Pro"))
            #expect(volume.commands.isEmpty)
            #expect(model.paired == nil)
            #expect(link.isClosed)
        }

        @Test func theCodeExpiresWithoutAnAnswer() async throws {
            let link = Self.answeringCode(then: [])
            let model = model(FakeNetwork { _ in link })
            model.pair(BridgeFixture.iPhone)
            #expect(await BridgeFixture.waitUntil { model.notice == .expired })
            #expect(model.phase == .idle)
            #expect(link.isClosed)
            #expect(volume.commands.isEmpty)
        }

        @Test func aPairedIPhoneConnectsOnItsOwnWhenItAppears() async throws {
            let paired = PairedIPhone(
                id: BridgeFixture.iPhone.id, name: "iPhone 17 Pro", pairedAt: .now)
            defaults.set(try JSONEncoder().encode(paired), forKey: "bridge.pairedIPhone")
            let link = Self.answeringCode(then: [
                .allowed(sharePort: 2049, exportPath: "/gaffer")
            ])
            let network = FakeNetwork { _ in link }
            let model = model(network)
            model.start()
            network.announce([BridgeFixture.iPhone])
            #expect(await BridgeFixture.waitUntil { model.isMounted })
            #expect(model.pairTitle(for: BridgeFixture.iPhone) == "Connect")
            await model.disconnect()
        }

        @Test func disconnectSaysByeAndUnmounts() async throws {
            let link = Self.answeringCode(then: [
                .allowed(sharePort: 2049, exportPath: "/gaffer")
            ])
            let model = model(FakeNetwork { _ in link })
            model.pair(BridgeFixture.iPhone)
            #expect(await BridgeFixture.waitUntil { model.isMounted })
            await model.disconnect()
            #expect(link.sent.last == .bye)
            #expect(volume.commands.last == .unmount(mountPoint, force: false))
            #expect(model.phase == .idle)
            #expect(model.notice == nil)
            #expect(model.reels.isEmpty)
        }

        @Test func aFailedMountReportsTheExitCode() async throws {
            volume.mountStatus = 75
            let link = Self.answeringCode(then: [
                .allowed(sharePort: 2049, exportPath: "/gaffer")
            ])
            let model = model(FakeNetwork { _ in link })
            model.pair(BridgeFixture.iPhone)
            #expect(await BridgeFixture.waitUntil { model.notice != nil })
            #expect(model.notice == .mountFailed(75))
            #expect(model.noticeText == "Couldn't mount the SSD (mount_nfs exit 75).")
            #expect(link.sent.last == .bye)
        }

        @Test func theIPhoneStoppingTheBridgeUnmounts() async throws {
            let link = Self.answeringCode(then: [
                .allowed(sharePort: 2049, exportPath: "/gaffer")
            ])
            let model = model(FakeNetwork { _ in link })
            model.pair(BridgeFixture.iPhone)
            #expect(await BridgeFixture.waitUntil { model.isMounted })
            link.push(.bye)
            #expect(
                await BridgeFixture.waitUntil { model.notice == .iPhoneStopped("iPhone 17 Pro") })
            #expect(volume.commands.last == .unmount(mountPoint, force: true))
            #expect(model.phase == .idle)
        }
    }
#endif
