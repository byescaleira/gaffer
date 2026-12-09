import Foundation

public struct BridgeFolderStore: Sendable {
    public static let key = "bridge.folder"
    private let suite: String?

    public init(suite: String? = nil) {
        self.suite = suite
    }

    private var defaults: UserDefaults {
        suite.flatMap { UserDefaults(suiteName: $0) } ?? .standard
    }

    public func remember(_ url: URL) {
        let didAccess = url.startAccessingSecurityScopedResource()
        defer { if didAccess { url.stopAccessingSecurityScopedResource() } }
        guard let data = try? url.bookmarkData(options: .minimalBookmark) else { return }
        defaults.set(data, forKey: Self.key)
    }

    public func resolve() -> URL? {
        guard let data = defaults.data(forKey: Self.key) else { return nil }
        var isStale = false
        guard
            let url = try? URL(
                resolvingBookmarkData: data, options: [], relativeTo: nil,
                bookmarkDataIsStale: &isStale)
        else { return nil }
        _ = url.startAccessingSecurityScopedResource()
        return FileManager.default.fileExists(atPath: url.path(percentEncoded: false)) ? url : nil
    }

    public var folderName: String? {
        guard let data = defaults.data(forKey: Self.key) else { return nil }
        var isStale = false
        return
            (try? URL(
                resolvingBookmarkData: data, options: [], relativeTo: nil,
                bookmarkDataIsStale: &isStale))?.lastPathComponent
    }
}
