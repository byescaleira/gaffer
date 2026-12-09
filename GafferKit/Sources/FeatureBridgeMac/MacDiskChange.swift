#if os(macOS)
    import Foundation
    import GafferDomain

    public enum MacDiskChange {
        public static let tolerance: Int64 = 50_000_000

        public static func change(baseline: Int64, current: Int64) -> Int64 {
            let used = baseline - current
            return abs(used) <= tolerance ? 0 : used
        }
    }

    public enum ResolvePreparer {
        public static func prepare(mount: URL) throws -> [URL] {
            let manager = FileManager.default
            let folders = ResolveLayout.paths(in: mount)
            for folder in folders {
                try manager.createDirectory(at: folder, withIntermediateDirectories: true)
            }
            let readme = mount.appending(path: ResolveLayout.root)
                .appending(path: ResolveLayout.readmeName)
            let text = ResolveLayout.settingsText(mount: mount)
            let current = try? String(contentsOf: readme, encoding: .utf8)
            if current != text {
                try Data(text.utf8).write(to: readme, options: .atomic)
            }
            return folders
        }

        public static func isPrepared(mount: URL) -> Bool {
            ResolveLayout.paths(in: mount).allSatisfy {
                var isDirectory: ObjCBool = false
                return FileManager.default.fileExists(
                    atPath: $0.path(percentEncoded: false), isDirectory: &isDirectory)
                    && isDirectory.boolValue
            }
        }
    }
#endif
