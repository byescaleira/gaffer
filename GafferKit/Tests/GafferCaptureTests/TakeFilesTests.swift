import Foundation
import GafferDomain
import Testing

@testable import GafferCapture

struct TakeFilesTests {
    let root = URL(fileURLWithPath: "/Documents", isDirectory: true)

    @Test func iPhoneTakesGoInTheReelFolder() {
        let target = TakeFiles.iPhoneTarget(root: root, name: TakeName(reel: 2, clip: 7)) { _ in
            false
        }
        #expect(target.movie.path() == "/Documents/A002/A002_C007.mov")
        #expect(target.sidecars.map { $0.path() } == ["/Documents/A002/A002_C007.json"])
        #expect(target.scoped.isEmpty)
    }

    @Test func iPhoneTakesNeverOverwriteAnExistingFile() {
        let taken: Set<String> = [
            "/Documents/A001/A001_C001.mov", "/Documents/A001/A001_C001-2.json",
        ]
        let movie = TakeFiles.iPhoneMovieURL(root: root, name: .first) {
            taken.contains($0.path())
        }
        #expect(movie.path() == "/Documents/A001/A001_C001-3.mov")
    }

    @Test func cameraRootIsTheDCIMFolder() {
        let movie = URL(fileURLWithPath: "/Volumes/SSD/DCIM/100APPLE/IMG_0001.mov")
        #expect(TakeFiles.cameraRoot(of: movie).path() == "/Volumes/SSD/DCIM/")
    }

    @Test func cameraRootFallsBackToTheTakeFolder() {
        let movie = URL(fileURLWithPath: "/Volumes/SSD/Takes/IMG_0001.mov")
        #expect(TakeFiles.cameraRoot(of: movie).path() == "/Volumes/SSD/Takes/")
    }

    @Test func sidecarSitsBesideTheMovie() {
        let movie = URL(fileURLWithPath: "/Volumes/SSD/DCIM/100APPLE/IMG_0001.mov")
        #expect(
            TakeFiles.sidecarURL(beside: movie).path() == "/Volumes/SSD/DCIM/100APPLE/IMG_0001.json"
        )
    }

    @Test func ssdTakesAreRenamedToTheTakeName() {
        let reserved = URL(fileURLWithPath: "/Volumes/SSD/DCIM/100APPLE/IMG_0001.mov")
        let reservedSidecar = URL(fileURLWithPath: "/Volumes/SSD/DCIM/100APPLE/IMG_0001.json")
        let renamedMovie = TakeFiles.renamedURL(reserved, name: .first)
        #expect(renamedMovie.path() == "/Volumes/SSD/DCIM/100APPLE/A001_C001.mov")
        let target = TakeFiles.renamed(
            TakeTarget(
                movie: reserved, sidecars: [reservedSidecar], scoped: [reserved, reservedSidecar]),
            to: renamedMovie)
        #expect(
            target.sidecars.map { $0.path() } == [
                "/Volumes/SSD/DCIM/100APPLE/A001_C001.json", reservedSidecar.path(),
            ])
        #expect(target.scoped == [reserved, reservedSidecar])
    }

    @Test func sidecarWriteFallsBackToTheNextCandidate() throws {
        let folder = FileManager.default.temporaryDirectory
            .appending(path: UUID().uuidString, directoryHint: .isDirectory)
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: folder) }
        let missing = folder.appending(path: "missing/A001_C001.json")
        let written = folder.appending(path: "A001_C001.json")
        try TakeFiles.write(Data("{}".utf8), to: [missing, written])
        #expect(try Data(contentsOf: written) == Data("{}".utf8))
        #expect(!FileManager.default.fileExists(atPath: missing.path()))
    }
}
