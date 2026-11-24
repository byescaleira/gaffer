#if os(macOS)
    import Foundation
    import GafferDomain

    public struct ResolveSettingRow: Identifiable, Equatable, Sendable {
        public let name: String
        public let path: String

        public var id: String { name }
    }

    public struct ResolveFolderRow: Identifiable, Equatable, Sendable {
        public let name: String
        public let purpose: String

        public var id: String { name }
    }

    extension MacBridgeModel {
        public var statusTitle: String {
            switch phase {
            case .idle:
                iPhones.isEmpty
                    ? String(appLocalized: "Looking for your iPhone")
                    : String(appLocalized: "iPhone found")
            case .connecting(let name): String(appLocalized: "Connecting to \(name)…")
            case .pairing: String(appLocalized: "Waiting for your iPhone…")
            case .mounting: String(appLocalized: "Mounting the SSD…")
            case .mounted(let share): String(appLocalized: "Connected to \(share.iPhoneName)")
            case .reconnecting: String(appLocalized: "Reconnecting…")
            }
        }

        public var sidebarDevice: String {
            switch phase {
            case .mounted(let share): share.iPhoneName
            case .pairing(let prompt): prompt.iPhoneName
            case .connecting(let name), .mounting(let name), .reconnecting(let name): name
            case .idle: paired?.name ?? String(appLocalized: "No iPhone")
            }
        }

        public var menuSymbol: String {
            switch phase {
            case .mounted: "externaldrive.badge.checkmark"
            case .reconnecting: "externaldrive.badge.exclamationmark"
            case .pairing, .connecting, .mounting: "externaldrive.badge.questionmark"
            case .idle: "externaldrive"
            }
        }

        public var noticeText: String? {
            guard let notice else { return nil }
            return switch notice {
            case .declined(let name): String(appLocalized: "\(name) declined this Mac.")
            case .expired: String(appLocalized: "The code expired. Pair again.")
            case .unreachable(let name):
                String(
                    appLocalized:
                        "Couldn't reach \(name). Check that both are on the same Wi-Fi or on the iPhone's Personal Hotspot."
                )
            case .mountFailed(let status):
                String(appLocalized: "Couldn't mount the SSD (mount_nfs exit \(Int(status))).")
            case .iPhoneStopped(let name):
                String(
                    appLocalized:
                        "\(name) stopped the bridge. Turn it on again there and the Mac mounts the SSD on its own."
                )
            case .lost(let name):
                String(
                    appLocalized:
                        "The connection to \(name) didn't come back in 2 minutes. The SSD was unmounted."
                )
            case .resolveFailed:
                String(appLocalized: "Couldn't create the Resolve folders on the SSD.")
            }
        }

        public func pairTitle(for iPhone: DiscoveredIPhone) -> String {
            isPaired(iPhone) ? String(appLocalized: "Connect") : String(appLocalized: "Pair")
        }

        public func pairMenuTitle(for iPhone: DiscoveredIPhone) -> String {
            isPaired(iPhone)
                ? String(appLocalized: "Connect to \(iPhone.name)")
                : String(appLocalized: "Pair with \(iPhone.name)")
        }

        public var pairingMessage: String {
            guard case .pairing(let prompt) = phase else { return "" }
            return String(
                appLocalized:
                    "\(prompt.iPhoneName) shows the same code. Tap Allow there; nothing to type here."
            )
        }

        public var displayCode: String {
            guard case .pairing(let prompt) = phase else { return "" }
            let half = prompt.code.count / 2
            return "\(prompt.code.prefix(half)) \(prompt.code.suffix(prompt.code.count - half))"
        }

        public var spokenCode: String {
            guard case .pairing(let prompt) = phase else { return "" }
            return prompt.code.map(String.init).joined(separator: " ")
        }

        public var reconnectingMessage: String {
            String(
                appLocalized:
                    "The connection to \(sidebarDevice) dropped. The Mac tries again every 5 s for 2 minutes and mounts ~/GafferSSD on its own."
            )
        }

        public var mountPathText: String { "~/\(BridgeConstants.mountFolderName)" }

        public var connectedSince: String {
            guard case .mounted(let share) = phase else { return "" }
            return share.since.formatted(.dateTime.hour().minute().locale(.app))
        }

        public var spaceText: String {
            guard let space else { return String(appLocalized: "Reading the SSD…") }
            return String(
                appLocalized: "\(Self.bytes(space.available)) free of \(Self.bytes(space.total))")
        }

        public var speedText: String {
            guard let readSpeed else {
                return isMeasuringSpeed
                    ? String(appLocalized: "Measuring…") : String(appLocalized: "Not measured")
            }
            return String(appLocalized: "\(Self.bytes(Int64(readSpeed)))/s")
        }

        public var speedFraction: Double {
            (readSpeed ?? 0) / BridgeConstants.proResHQ4K25BytesPerSecond
        }

        public var speedIsEnough: Bool {
            (readSpeed ?? 0) >= BridgeConstants.proResHQ4K25BytesPerSecond
        }

        public var speedFootnote: String {
            String(
                appLocalized:
                    "ProRes 422 HQ 4K at 25 fps needs \(Self.bytes(Int64(BridgeConstants.proResHQ4K25BytesPerSecond)))/s without proxies."
            )
        }

        public var macDiskText: String { Self.bytes(abs(macDiskChange)) }

        public var macDiskIsUnchanged: Bool { macDiskChange == 0 }

        public func reelTitle(_ reel: ReelGroup) -> String {
            let takes = String(appLocalized: "\(reel.takes.count) takes")
            return [reel.reel, takes, Self.bytes(reel.totalBytes)].joined(separator: " · ")
        }

        public func takeDetail(_ take: TakeSummary) -> String {
            let sidecar = take.sidecar
            let shutter = String(sidecar.shutterDenominator)
            let iso = String(Int(sidecar.iso))
            let kelvin = String(sidecar.kelvin)
            let rate = String(sidecar.framesPerSecond)
            return String(appLocalized: "1/\(shutter) · ISO \(iso) · \(kelvin) K · \(rate) fps")
        }

        public func takeDuration(_ take: TakeSummary) -> String {
            Duration.seconds(take.sidecar.durationSeconds)
                .formatted(.time(pattern: .minuteSecond).locale(.app))
        }

        public func takeSize(_ take: TakeSummary) -> String {
            take.sizeBytes.map(Self.bytes) ?? ""
        }

        public var resolveSettings: [ResolveSettingRow] {
            let base = mountPoint.appending(path: ResolveLayout.root).plainPath
            return [
                ResolveSettingRow(name: "Cache files location", path: "\(base)/Cache"),
                ResolveSettingRow(name: "Gallery stills location", path: "\(base)/Gallery"),
                ResolveSettingRow(name: "Proxy generation location", path: "\(base)/Proxies"),
                ResolveSettingRow(name: "Render location", path: "\(base)/Renders"),
                ResolveSettingRow(name: "Project backup location", path: "\(base)/Backups"),
            ]
        }

        public var resolveFolders: [ResolveFolderRow] {
            [
                ResolveFolderRow(
                    name: "Cache", purpose: String(appLocalized: "Render cache and optimized media")
                ),
                ResolveFolderRow(
                    name: "Gallery", purpose: String(appLocalized: "Stills and PowerGrades")),
                ResolveFolderRow(name: "Proxies", purpose: String(appLocalized: "Proxy media")),
                ResolveFolderRow(
                    name: "Renders", purpose: String(appLocalized: "What Resolve and Claude export")
                ),
                ResolveFolderRow(name: "Backups", purpose: String(appLocalized: "Project backups")),
            ]
        }

        static func bytes(_ value: Int64) -> String {
            value.formatted(.byteCount(style: .file, spellsOutZero: false).locale(.app))
        }
    }
#endif
