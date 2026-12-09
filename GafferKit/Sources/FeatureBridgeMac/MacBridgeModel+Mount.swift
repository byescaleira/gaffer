#if os(macOS)
    import Foundation
    import GafferDomain

    extension MacBridgeModel {
        static let systemVolume = URL(filePath: "/")

        func mount(
            host: String, port: Int, exportPath: String, iPhoneName: String, reconnecting: Bool
        ) async -> CommandResult {
            if !reconnecting { phase = .mounting(iPhoneName) }
            guard BridgeHost.isAcceptable(host) else { return CommandResult(status: -1) }
            try? FileManager.default.createDirectory(
                at: mountPoint, withIntermediateDirectories: true)
            if await inspector.isMounted(at: mountPoint) {
                _ = await runner.run(.unmount(mountPoint, force: true))
            }
            let result = await runner.run(
                .mount(host: host, port: port, exportPath: exportPath, at: mountPoint))
            guard result.succeeded else { return result }
            hasMount = true
            if baseline == nil {
                baseline = await inspector.importantAvailable(at: Self.systemVolume)
            }
            phase = .mounted(MountedShare(iPhoneName: iPhoneName, host: host, since: now()))
            notice = nil
            await refresh()
            startRefreshing()
            Task { await measureSpeed() }
            return result
        }

        func unmount(force: Bool) async {
            stopRefreshing()
            guard hasMount else { return }
            hasMount = false
            _ = await runner.run(.unmount(mountPoint, force: force))
        }

        public func refresh() async {
            guard isMounted else { return }
            guard await inspector.isMounted(at: mountPoint) else {
                connectionDropped()
                return
            }
            space = await inspector.space(at: mountPoint)
            if let baseline,
                let current = await inspector.importantAvailable(at: Self.systemVolume)
            {
                macDiskChange = MacDiskChange.change(baseline: baseline, current: current)
            }
            let root = mountPoint
            reels = await Task.detached(priority: .utility) { TakeCatalog.load(from: root) }.value
            resolvePrepared = await Task.detached(priority: .utility) {
                ResolvePreparer.isPrepared(mount: root)
            }.value
        }

        public func measureSpeed() async {
            guard isMounted, !isMeasuringSpeed, let file = largestTake else { return }
            isMeasuringSpeed = true
            defer { isMeasuringSpeed = false }
            if let measured = await probe.bytesPerSecond(reading: file) {
                readSpeed = measured
            }
        }

        public func prepareResolve() async {
            guard isMounted else { return }
            let root = mountPoint
            let prepared = await Task.detached(priority: .userInitiated) {
                (try? ResolvePreparer.prepare(mount: root)) != nil
            }.value
            resolvePrepared = prepared
            if !prepared { notice = .resolveFailed }
        }

        public func copySettings() {
            workspace.copy(resolveSettingsText)
        }

        public var resolveSettingsText: String {
            ResolveLayout.settingsText(mount: mountPoint)
        }

        var largestTake: URL? {
            reels.flatMap(\.takes)
                .filter { $0.movie != nil }
                .max { ($0.sizeBytes ?? 0) < ($1.sizeBytes ?? 0) }?
                .movie
        }

        func startRefreshing() {
            refreshing?.cancel()
            let interval = timing.refreshInterval
            refreshing = Task { [weak self] in
                while (try? await Task.sleep(for: interval)) != nil {
                    await self?.refresh()
                }
            }
        }

        func stopRefreshing() {
            refreshing?.cancel()
            refreshing = nil
        }
    }
#endif
