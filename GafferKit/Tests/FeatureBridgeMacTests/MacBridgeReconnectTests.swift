#if os(macOS)
    import Foundation
    import GafferDomain
    import Testing

    @testable import FeatureBridgeMac

    @MainActor
    struct MacBridgeReconnectTests {
        let volume = FakeVolume()
        let workspace = FakeWorkspace()
        let mountPoint: URL

        init() throws {
            mountPoint = try BridgeFixture.temporaryFolder().appending(path: "GafferSSD")
        }

        func model(_ network: FakeNetwork) -> MacBridgeModel {
            MacBridgeModel(
                network: network, runner: volume, inspector: volume, probe: volume,
                workspace: workspace, defaults: BridgeFixture.defaults(), mountPoint: mountPoint,
                macName: "MacBook Pro", timing: BridgeFixture.timing)
        }

        nonisolated static func allowing() -> FakeLink {
            FakeLink { message in
                guard case .hello = message else { return [] }
                return [
                    .code(iPhoneName: "iPhone 17 Pro", iPhoneHalf: "phone-half"),
                    .allowed(sharePort: 2049, exportPath: "/gaffer"),
                ]
            }
        }

        @Test func theStandardTimingRetriesEveryFiveSecondsForTwoMinutes() {
            #expect(MacBridgeTiming.standard.reconnectInterval == .seconds(5))
            #expect(MacBridgeTiming.standard.reconnectAttempts == 24)
            #expect(MacBridgeTiming.standard.pairingTimeout == .seconds(120))
        }

        @Test func aDroppedConnectionRemountsOnItsOwn() async throws {
            let network = FakeNetwork { attempt in
                attempt == 2 ? nil : Self.allowing()
            }
            let model = model(network)
            model.pair(BridgeFixture.iPhone)
            #expect(await BridgeFixture.waitUntil { model.isMounted })
            let first = try #require(network.links.first)
            first.drop()
            #expect(await BridgeFixture.waitUntil { network.attempts >= 3 && model.isMounted })
            #expect(volume.commands.contains(.unmount(mountPoint, force: true)))
            let mounts = volume.commands.filter { $0.executable == ShellCommand.mountNFS }
            #expect(mounts.count == 2)
            #expect(model.notice == nil)
            await model.disconnect()
        }

        @Test func reconnectingShowsItsState() async throws {
            let network = FakeNetwork { attempt in attempt == 1 ? Self.allowing() : nil }
            let model = model(network)
            model.pair(BridgeFixture.iPhone)
            #expect(await BridgeFixture.waitUntil { model.isMounted })
            try #require(network.links.first).drop()
            #expect(await BridgeFixture.waitUntil { model.phase == .reconnecting("iPhone 17 Pro") })
            #expect(model.statusTitle == "Reconnecting…")
            #expect(model.menuSymbol == "externaldrive.badge.exclamationmark")
        }

        @Test func itGivesUpAfterTheWindow() async throws {
            let network = FakeNetwork { attempt in attempt == 1 ? Self.allowing() : nil }
            let model = model(network)
            model.pair(BridgeFixture.iPhone)
            #expect(await BridgeFixture.waitUntil { model.isMounted })
            try #require(network.links.first).drop()
            #expect(await BridgeFixture.waitUntil { model.notice == .lost("iPhone 17 Pro") })
            #expect(model.phase == .idle)
            #expect(network.attempts == 1 + BridgeFixture.timing.reconnectAttempts)
            #expect(!volume.mounted)
        }

        @Test func aMountThatVanishesCountsAsADrop() async throws {
            let network = FakeNetwork { _ in Self.allowing() }
            let model = model(network)
            model.pair(BridgeFixture.iPhone)
            #expect(await BridgeFixture.waitUntil { model.isMounted })
            volume.mounted = false
            await model.refresh()
            #expect(await BridgeFixture.waitUntil { network.attempts >= 2 && model.isMounted })
            await model.disconnect()
        }
    }
#endif
