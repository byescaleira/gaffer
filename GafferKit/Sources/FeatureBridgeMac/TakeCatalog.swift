#if os(macOS)
    import Foundation
    import GafferDomain

    public struct TakeSummary: Identifiable, Equatable, Sendable {
        public let sidecar: TakeSidecar
        public let movie: URL?
        public let sizeBytes: Int64?

        public init(sidecar: TakeSidecar, movie: URL?, sizeBytes: Int64?) {
            self.sidecar = sidecar
            self.movie = movie
            self.sizeBytes = sizeBytes
        }

        public var id: String { sidecar.clip }
    }

    public struct ReelGroup: Identifiable, Equatable, Sendable {
        public let reel: String
        public let takes: [TakeSummary]

        public init(reel: String, takes: [TakeSummary]) {
            self.reel = reel
            self.takes = takes
        }

        public var id: String { reel }

        public var totalBytes: Int64 { takes.compactMap(\.sizeBytes).reduce(0, +) }

        public var latest: Date? { takes.map(\.sidecar.startedAt).max() }
    }

    public enum TakeCatalog {
        public static let movieExtension = "mov"
        static let maximumDepth = 2

        public static func load(from root: URL) -> [ReelGroup] {
            let manager = FileManager.default
            guard
                let walker = manager.enumerator(
                    at: root, includingPropertiesForKeys: [.isDirectoryKey],
                    options: [.skipsHiddenFiles, .skipsPackageDescendants])
            else { return [] }
            var takes: [TakeSummary] = []
            while let url = walker.nextObject() as? URL {
                if walker.level >= maximumDepth { walker.skipDescendants() }
                if url.lastPathComponent == ResolveLayout.root { walker.skipDescendants() }
                guard url.pathExtension == TakeSidecar.fileExtension,
                    let take = summary(at: url)
                else { continue }
                takes.append(take)
            }
            return group(takes)
        }

        public static func group(_ takes: [TakeSummary]) -> [ReelGroup] {
            Dictionary(grouping: takes, by: \.sidecar.reel)
                .map { reel, takes in
                    ReelGroup(reel: reel, takes: takes.sorted { $0.sidecar.clip > $1.sidecar.clip })
                }
                .sorted { $0.reel > $1.reel }
        }

        static func summary(at url: URL) -> TakeSummary? {
            guard let data = try? Data(contentsOf: url),
                let sidecar = try? TakeSidecar.decode(data),
                sidecar.format == TakeSidecar.currentFormat
            else { return nil }
            let movie = url.deletingPathExtension().appendingPathExtension(movieExtension)
            let size = (try? movie.resourceValues(forKeys: [.fileSizeKey]))?.fileSize
            return TakeSummary(
                sidecar: sidecar, movie: size == nil ? nil : movie, sizeBytes: size.map(Int64.init))
        }
    }
#endif
