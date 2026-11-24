#if os(macOS)
    import AppKit
    import Foundation

    extension URL {
        var plainPath: String {
            let path = standardizedFileURL.path(percentEncoded: false)
            return path.count > 1 && path.hasSuffix("/") ? String(path.dropLast()) : path
        }
    }

    public struct ProcessCommandRunner: CommandRunner {
        public init() {}

        public func run(_ command: ShellCommand) async -> CommandResult {
            await withCheckedContinuation { finished in
                let process = Process()
                process.executableURL = URL(filePath: command.executable)
                process.arguments = command.arguments
                process.standardOutput = FileHandle.nullDevice
                process.standardError = FileHandle.nullDevice
                process.terminationHandler = { ended in
                    finished.resume(returning: CommandResult(status: ended.terminationStatus))
                }
                do {
                    try process.run()
                } catch {
                    finished.resume(returning: CommandResult(status: -1))
                }
            }
        }
    }

    public struct FileVolumeInspector: VolumeInspector {
        public init() {}

        public func space(at url: URL) async -> VolumeSpace? {
            let path = url.plainPath
            return await Task.detached(priority: .utility) {
                let keys: Set<URLResourceKey> = [
                    .volumeTotalCapacityKey, .volumeAvailableCapacityKey,
                ]
                let values = try? URL(filePath: path).resourceValues(forKeys: keys)
                guard let total = values?.volumeTotalCapacity,
                    let available = values?.volumeAvailableCapacity
                else { return nil }
                return VolumeSpace(total: Int64(total), available: Int64(available))
            }.value
        }

        public func importantAvailable(at url: URL) async -> Int64? {
            let path = url.plainPath
            return await Task.detached(priority: .utility) {
                let values = try? URL(filePath: path).resourceValues(forKeys: [
                    .volumeAvailableCapacityForImportantUsageKey
                ])
                return values?.volumeAvailableCapacityForImportantUsage
            }.value
        }

        public func isMounted(at url: URL) async -> Bool {
            let path = url.plainPath
            return await Task.detached(priority: .utility) {
                Self.mountPoints().contains(path)
            }.value
        }

        private static func mountPoints() -> Set<String> {
            let count = getfsstat(nil, 0, MNT_NOWAIT)
            guard count > 0 else { return [] }
            var entries: [statfs] = Array(repeating: .init(), count: Int(count))
            let size = Int32(MemoryLayout<statfs>.stride * entries.count)
            let filled = Int(getfsstat(&entries, size, MNT_NOWAIT))
            guard filled > 0 else { return [] }
            return Set(
                entries.prefix(filled).map { entry in
                    withUnsafeBytes(of: entry.f_mntonname) { bytes in
                        String(decoding: bytes.prefix { $0 != 0 }, as: UTF8.self)
                    }
                })
        }
    }

    public struct FileSpeedProbe: SpeedProbe {
        public static let sampleBytes = 32 * 1024 * 1024

        public init() {}

        public func bytesPerSecond(reading file: URL) async -> Double? {
            let path = file.plainPath
            return await Task.detached(priority: .utility) {
                Self.measure(path)
            }.value
        }

        private static func measure(_ path: String) -> Double? {
            let descriptor = Darwin.open(path, O_RDONLY)
            guard descriptor >= 0 else { return nil }
            defer { Darwin.close(descriptor) }
            _ = fcntl(descriptor, F_NOCACHE, 1)
            var buffer = [UInt8](repeating: 0, count: 1 << 20)
            let clock = ContinuousClock()
            let start = clock.now
            var total = 0
            while total < sampleBytes {
                let count = buffer.withUnsafeMutableBytes {
                    Darwin.read(descriptor, $0.baseAddress, $0.count)
                }
                guard count > 0 else { break }
                total += count
            }
            let elapsed = start.duration(to: clock.now)
            let seconds =
                Double(elapsed.components.seconds) + Double(elapsed.components.attoseconds) / 1e18
            guard total > 0, seconds > 0 else { return nil }
            return Double(total) / seconds
        }
    }

    @MainActor
    public struct SystemWorkspace: BridgeWorkspace {
        public init() {}

        public func open(_ url: URL) {
            NSWorkspace.shared.open(url)
        }

        public func copy(_ text: String) {
            NSPasteboard.general.clearContents()
            NSPasteboard.general.setString(text, forType: .string)
        }

        public func quit() {
            NSApplication.shared.terminate(nil)
        }
    }
#endif
