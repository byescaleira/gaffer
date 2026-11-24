import Foundation
import GafferDomain

struct TakeTarget: Equatable, Sendable {
    let movie: URL
    let sidecars: [URL]
    let scoped: [URL]
}

enum TakeFiles {
    static let movieExtension = "mov"

    static func sidecarURL(beside movie: URL) -> URL {
        movie.deletingPathExtension().appendingPathExtension(TakeSidecar.fileExtension)
    }

    static func reelFolder(root: URL, name: TakeName) -> URL {
        root.appending(path: name.reelName, directoryHint: .isDirectory)
    }

    static func iPhoneMovieURL(root: URL, name: TakeName, exists: (URL) -> Bool) -> URL {
        let folder = reelFolder(root: root, name: name)
        var stem = name.fileStem
        var attempt = 1
        while true {
            let movie = folder.appending(path: stem).appendingPathExtension(movieExtension)
            if !exists(movie), !exists(sidecarURL(beside: movie)) { return movie }
            attempt += 1
            stem = "\(name.fileStem)-\(attempt)"
        }
    }

    static func iPhoneTarget(root: URL, name: TakeName, exists: (URL) -> Bool) -> TakeTarget {
        let movie = iPhoneMovieURL(root: root, name: name, exists: exists)
        return TakeTarget(movie: movie, sidecars: [sidecarURL(beside: movie)], scoped: [])
    }

    static func cameraRoot(of movie: URL) -> URL {
        var folder = movie.deletingLastPathComponent()
        while folder.pathComponents.count > 1 {
            if folder.lastPathComponent.uppercased() == dcimFolder { return folder }
            folder = folder.deletingLastPathComponent()
        }
        return movie.deletingLastPathComponent()
    }

    static let dcimFolder = "DCIM"

    static func renamedURL(_ reserved: URL, name: TakeName) -> URL {
        reserved.deletingLastPathComponent().appending(path: name.fileStem)
            .appendingPathExtension(movieExtension)
    }

    static func renamed(_ target: TakeTarget, to movie: URL) -> TakeTarget {
        TakeTarget(
            movie: movie, sidecars: [sidecarURL(beside: movie)] + target.sidecars,
            scoped: target.scoped)
    }

    static func write(_ data: Data, to candidates: [URL]) throws {
        var failure: (any Error)?
        for url in candidates {
            do {
                try data.write(to: url, options: .atomic)
                return
            } catch {
                failure = error
            }
            do {
                try data.write(to: url)
                return
            } catch {
                failure = error
            }
        }
        throw failure ?? CameraError.recordingFailed
    }
}

#if os(iOS) && !targetEnvironment(simulator)
    @preconcurrency import AVFoundation

    extension AVCameraEngine {
        var connectedSSD: AVExternalStorageDevice? {
            AVExternalStorageDeviceDiscoverySession.shared?.externalStorageDevices
                .first { $0.isConnected }
        }

        var ssdAllowed: Bool { AVExternalStorageDevice.authorizationStatus == .authorized }

        static var iPhoneRoot: URL { URL.documentsDirectory }

        static var iPhoneFreeBytes: Int64 {
            let values = try? iPhoneRoot.resourceValues(forKeys: [
                .volumeAvailableCapacityForImportantUsageKey
            ])
            return values?.volumeAvailableCapacityForImportantUsage ?? 0
        }

        static func identity(of device: AVExternalStorageDevice) -> String {
            device.uuid?.uuidString ?? device.displayName ?? device.description
        }

        public func storage(destination: RecordingDestination) async -> StorageStatus? {
            switch destination {
            case .externalSSD:
                guard let ssd = connectedSSD, ssdAllowed else { return nil }
                return StorageStatus(destination: .externalSSD, freeBytes: Int64(ssd.freeSize))
            case .iPhone:
                return StorageStatus(destination: .iPhone, freeBytes: Self.iPhoneFreeBytes)
            }
        }

        public func ssdIdentity() -> String? { connectedSSD.map(Self.identity) }

        public func externalRootURL() -> URL? {
            guard let ssd = connectedSSD, ssdAllowed,
                let movie = try? ssd.nextAvailableURLs(withPathExtensions: [
                    TakeFiles.movieExtension
                ]).first
            else { return nil }
            rootScope?.stopAccessingSecurityScopedResource()
            rootScope = movie.startAccessingSecurityScopedResource() ? movie : nil
            return TakeFiles.cameraRoot(of: movie)
        }

        func requestExternalStorageAccess() async -> Bool {
            switch AVExternalStorageDevice.authorizationStatus {
            case .authorized: return true
            case .notDetermined: return await AVExternalStorageDevice.requestAccess()
            default: return false
            }
        }

        func reserveTarget(name: TakeName, destination: RecordingDestination) throws -> TakeTarget {
            switch destination {
            case .externalSSD:
                guard let ssd = connectedSSD, ssdAllowed else { throw CameraError.recordingFailed }
                let urls = try ssd.nextAvailableURLs(withPathExtensions: [
                    TakeFiles.movieExtension, TakeSidecar.fileExtension,
                ])
                guard urls.count == 2 else { throw CameraError.recordingFailed }
                for url in urls { _ = url.startAccessingSecurityScopedResource() }
                return TakeTarget(movie: urls[0], sidecars: [urls[1]], scoped: urls)
            case .iPhone:
                let folder = TakeFiles.reelFolder(root: Self.iPhoneRoot, name: name)
                try FileManager.default.createDirectory(
                    at: folder, withIntermediateDirectories: true)
                var values = URLResourceValues()
                values.isExcludedFromBackup = true
                var excluded = folder
                try excluded.setResourceValues(values)
                return TakeFiles.iPhoneTarget(root: Self.iPhoneRoot, name: name) {
                    FileManager.default.fileExists(atPath: $0.path())
                }
            }
        }

        func settle(_ target: TakeTarget, name: TakeName) -> TakeTarget {
            guard !target.scoped.isEmpty else { return target }
            let renamed = TakeFiles.renamedURL(target.movie, name: name)
            guard renamed != target.movie,
                !FileManager.default.fileExists(atPath: renamed.path()),
                (try? FileManager.default.moveItem(at: target.movie, to: renamed)) != nil
            else { return target }
            return TakeFiles.renamed(target, to: renamed)
        }

        public func writeSidecar(_ sidecar: TakeSidecar, beside movieURL: URL) async throws {
            let target =
                sidecarTargets[movieURL]
                ?? TakeTarget(
                    movie: movieURL, sidecars: [TakeFiles.sidecarURL(beside: movieURL)], scoped: [])
            try TakeFiles.write(sidecar.encoded(), to: target.sidecars)
            sidecarTargets[movieURL] = nil
            for url in target.scoped { url.stopAccessingSecurityScopedResource() }
        }
    }
#endif
