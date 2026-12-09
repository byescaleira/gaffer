import Foundation

enum SpeedTest {
    static let size = 256 * 1_048_576
    static let chunk = 4 * 1_048_576

    static func run(in root: URL, bytes: Int = size) async throws -> SpeedTestResult {
        try await Task.detached(priority: .utility) {
            try measure(in: root, bytes: bytes)
        }.value
    }

    nonisolated static func measure(in root: URL, bytes: Int) throws -> SpeedTestResult {
        let url = root.appending(path: ".gaffer-speed-\(UUID().uuidString).tmp")
        defer { try? FileManager.default.removeItem(at: url) }
        guard FileManager.default.createFile(atPath: url.path(percentEncoded: false), contents: nil)
        else { throw CocoaError(.fileWriteUnknown) }
        let block = Data(repeating: 0xA5, count: min(chunk, max(bytes, 1)))
        let writer = try FileHandle(forWritingTo: url)
        _ = fcntl(writer.fileDescriptor, F_NOCACHE, 1)
        let writeStart = ContinuousClock.now
        var written = 0
        while written < bytes {
            try writer.write(contentsOf: block)
            written += block.count
        }
        _ = fcntl(writer.fileDescriptor, F_FULLFSYNC)
        try writer.close()
        let writeTime = seconds(writeStart.duration(to: .now))
        let reader = try FileHandle(forReadingFrom: url)
        _ = fcntl(reader.fileDescriptor, F_NOCACHE, 1)
        let readStart = ContinuousClock.now
        var read = 0
        while let data = try reader.read(upToCount: chunk), !data.isEmpty {
            read += data.count
        }
        try reader.close()
        let readTime = seconds(readStart.duration(to: .now))
        return SpeedTestResult(
            readBytesPerSecond: rate(bytes: read, seconds: readTime),
            writeBytesPerSecond: rate(bytes: written, seconds: writeTime))
    }

    nonisolated static func seconds(_ duration: Duration) -> Double {
        let parts = duration.components
        return Double(parts.seconds) + Double(parts.attoseconds) / 1e18
    }

    nonisolated static func rate(bytes: Int, seconds: Double) -> Double {
        seconds > 0 ? Double(bytes) / seconds : 0
    }
}
