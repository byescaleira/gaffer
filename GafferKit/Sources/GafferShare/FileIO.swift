import Darwin
import Foundation

public enum FileIO {
    public static let maxTransfer = 1 << 20

    public static func attributes(_ path: String) throws(NFSStatus) -> NFSAttributes {
        var info = stat()
        guard lstat(path, &info) == 0 else { throw .current }
        return NFSAttributes(info)
    }

    public static func attributesIfPresent(_ path: String) -> NFSAttributes? {
        try? attributes(path)
    }

    public static func read(_ path: String, offset: UInt64, count: Int) throws(NFSStatus)
        -> (data: Data, eof: Bool)
    {
        let start = try fileOffset(offset)
        let descriptor = open(path, O_RDONLY | O_NOFOLLOW)
        guard descriptor >= 0 else { throw .current }
        defer { close(descriptor) }
        let wanted = min(max(count, 0), maxTransfer)
        var data = Data(count: wanted)
        let readCount = data.withUnsafeMutableBytes {
            pread(descriptor, $0.baseAddress, wanted, start)
        }
        guard readCount >= 0 else { throw .current }
        data.count = readCount
        var info = stat()
        let size = fstat(descriptor, &info) == 0 ? UInt64(max(info.st_size, 0)) : 0
        let (end, overflow) = offset.addingReportingOverflow(UInt64(readCount))
        return (data, overflow || end >= size)
    }

    public static func write(_ path: String, offset: UInt64, data: Data, sync: Bool)
        throws(NFSStatus) -> Int
    {
        let start = try fileOffset(offset)
        let descriptor = open(path, O_WRONLY | O_NOFOLLOW)
        guard descriptor >= 0 else { throw .current }
        defer { close(descriptor) }
        let written = data.withUnsafeBytes {
            pwrite(descriptor, $0.baseAddress, data.count, start)
        }
        guard written >= 0 else { throw .current }
        if sync { fsync(descriptor) }
        return written
    }

    public static func flush(_ path: String) throws(NFSStatus) {
        let descriptor = open(path, O_RDONLY | O_NOFOLLOW)
        guard descriptor >= 0 else { throw .current }
        defer { close(descriptor) }
        guard fsync(descriptor) == 0 else { throw .current }
    }

    public static func create(_ path: String, mode: UInt32, exclusive: Bool) throws(NFSStatus) {
        let flags = O_CREAT | O_WRONLY | O_NOFOLLOW | (exclusive ? O_EXCL : 0)
        let descriptor = open(path, flags, mode_t(mode & 0o7777))
        guard descriptor >= 0 else { throw .current }
        close(descriptor)
    }

    public static func makeDirectory(_ path: String, mode: UInt32) throws(NFSStatus) {
        guard mkdir(path, mode_t(mode & 0o7777)) == 0 else { throw .current }
    }

    public static func remove(_ path: String) throws(NFSStatus) {
        guard unlink(path) == 0 else { throw .current }
    }

    public static func removeDirectory(_ path: String) throws(NFSStatus) {
        guard rmdir(path) == 0 else { throw .current }
    }

    public static func rename(_ source: String, to destination: String) throws(NFSStatus) {
        guard Darwin.rename(source, destination) == 0 else { throw .current }
    }

    public static func apply(_ change: AttributeChange, to path: String) throws(NFSStatus) {
        if let mode = change.mode, lchmod(path, mode_t(mode & 0o7777)) != 0 { throw .current }
        if let size = change.size { try truncate(path, to: fileOffset(size)) }
        guard change.accessed != .keep || change.modified != .keep else { return }
        let times = [timespec(change.accessed), timespec(change.modified)]
        guard utimensat(AT_FDCWD, path, times, AT_SYMLINK_NOFOLLOW) == 0 else { throw .current }
    }

    public static func names(in path: String) throws(NFSStatus) -> [String] {
        guard try attributes(path).isDirectory else { throw .notDirectory }
        guard let names = try? FileManager.default.contentsOfDirectory(atPath: path) else {
            throw (try? attributes(path))?.isDirectory == false ? .notDirectory : .noEntry
        }
        return names.sorted()
    }

    public static func space(_ path: String) throws(NFSStatus) -> VolumeSpace {
        var info = statfs()
        guard statfs(path, &info) == 0 else { throw .current }
        let block = UInt64(info.f_bsize)
        return VolumeSpace(
            totalBytes: UInt64(info.f_blocks) * block, freeBytes: UInt64(info.f_bfree) * block,
            availableBytes: UInt64(info.f_bavail) * block, totalFiles: UInt64(info.f_files),
            freeFiles: UInt64(info.f_ffree))
    }

    public static func isCaseSensitive(_ path: String) -> Bool {
        pathconf(path, _PC_CASE_SENSITIVE) == 1
    }

    static func fileOffset(_ value: UInt64) throws(NFSStatus) -> off_t {
        guard let offset = off_t(exactly: value) else { throw .invalid }
        return offset
    }

    private static func truncate(_ path: String, to size: off_t) throws(NFSStatus) {
        let descriptor = open(path, O_WRONLY | O_NOFOLLOW)
        guard descriptor >= 0 else { throw .current }
        defer { close(descriptor) }
        guard ftruncate(descriptor, size) == 0 else { throw .current }
    }

    private static func timespec(_ change: TimeChange) -> Darwin.timespec {
        switch change {
        case .keep: Darwin.timespec(tv_sec: 0, tv_nsec: Int(UTIME_OMIT))
        case .serverNow: Darwin.timespec(tv_sec: 0, tv_nsec: Int(UTIME_NOW))
        case .client(let time): time.spec
        }
    }
}
