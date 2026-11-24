import Darwin
import Foundation

public enum NFSStatus: UInt32, Error, Sendable {
    case ok = 0
    case notPermitted = 1
    case noEntry = 2
    case io = 5
    case access = 13
    case exists = 17
    case crossDevice = 18
    case notDirectory = 20
    case isDirectory = 21
    case invalid = 22
    case fileTooBig = 27
    case noSpace = 28
    case readOnly = 30
    case nameTooLong = 63
    case notEmpty = 66
    case stale = 70
    case badHandle = 10001
    case notSynchronized = 10002
    case notSupported = 10004
    case tooSmall = 10005
    case serverFault = 10006
    case jukebox = 10008

    public init(errno code: Int32) {
        switch code {
        case EPERM: self = .notPermitted
        case ENOENT: self = .noEntry
        case EACCES: self = .access
        case EEXIST: self = .exists
        case EXDEV: self = .crossDevice
        case ENOTDIR: self = .notDirectory
        case EISDIR: self = .isDirectory
        case EINVAL: self = .invalid
        case EFBIG: self = .fileTooBig
        case ENOSPC: self = .noSpace
        case EROFS: self = .readOnly
        case ENAMETOOLONG: self = .nameTooLong
        case ENOTEMPTY: self = .notEmpty
        default: self = .io
        }
    }

    public static var current: NFSStatus { NFSStatus(errno: errno) }
}

public struct NFSTime: Sendable, Equatable {
    public var seconds: UInt32
    public var nanoseconds: UInt32

    public init(seconds: UInt32, nanoseconds: UInt32) {
        self.seconds = seconds
        self.nanoseconds = nanoseconds
    }

    init(_ spec: timespec) {
        seconds = UInt32(truncatingIfNeeded: spec.tv_sec)
        nanoseconds = UInt32(truncatingIfNeeded: spec.tv_nsec)
    }

    var spec: timespec { timespec(tv_sec: Int(seconds), tv_nsec: Int(nanoseconds)) }

    func encode(into writer: inout XDRWriter) {
        writer.uint32(seconds)
        writer.uint32(nanoseconds)
    }

    static func decode(_ reader: inout XDRReader) throws(XDRError) -> NFSTime {
        NFSTime(seconds: try reader.uint32(), nanoseconds: try reader.uint32())
    }
}

public struct NFSAttributes: Sendable, Equatable {
    public var isDirectory: Bool
    public var mode: UInt32
    public var links: UInt32
    public var uid: UInt32
    public var gid: UInt32
    public var size: UInt64
    public var used: UInt64
    public var fileSystem: UInt64
    public var fileID: UInt64
    public var accessed: NFSTime
    public var modified: NFSTime
    public var changed: NFSTime

    init(_ info: stat) {
        isDirectory = info.st_mode & S_IFMT == S_IFDIR
        mode = UInt32(info.st_mode & 0o7777)
        links = UInt32(info.st_nlink)
        uid = info.st_uid
        gid = info.st_gid
        size = UInt64(max(info.st_size, 0))
        used = UInt64(max(info.st_blocks, 0)) * 512
        fileSystem = UInt64(UInt32(bitPattern: info.st_dev))
        fileID = info.st_ino
        accessed = NFSTime(info.st_atimespec)
        modified = NFSTime(info.st_mtimespec)
        changed = NFSTime(info.st_ctimespec)
    }

    func encode(into writer: inout XDRWriter) {
        writer.uint32(isDirectory ? 2 : 1)
        writer.uint32(mode)
        writer.uint32(links)
        writer.uint32(uid)
        writer.uint32(gid)
        writer.uint64(size)
        writer.uint64(used)
        writer.uint32(0)
        writer.uint32(0)
        writer.uint64(fileSystem)
        writer.uint64(fileID)
        accessed.encode(into: &writer)
        modified.encode(into: &writer)
        changed.encode(into: &writer)
    }

    func encodeWeak(into writer: inout XDRWriter) {
        writer.uint64(size)
        modified.encode(into: &writer)
        changed.encode(into: &writer)
    }
}

extension XDRWriter {
    mutating func postOp(_ attributes: NFSAttributes?) {
        bool(attributes != nil)
        attributes?.encode(into: &self)
    }

    mutating func wcc(before: NFSAttributes?, after: NFSAttributes?) {
        bool(before != nil)
        before?.encodeWeak(into: &self)
        postOp(after)
    }
}

public enum TimeChange: Sendable, Equatable {
    case keep
    case serverNow
    case client(NFSTime)

    static func decode(_ reader: inout XDRReader) throws(XDRError) -> TimeChange {
        switch try reader.uint32() {
        case 1: .serverNow
        case 2: .client(try NFSTime.decode(&reader))
        default: .keep
        }
    }
}

public struct AttributeChange: Sendable, Equatable {
    public var mode: UInt32?
    public var size: UInt64?
    public var accessed: TimeChange = .keep
    public var modified: TimeChange = .keep

    public init(mode: UInt32? = nil, size: UInt64? = nil) {
        self.mode = mode
        self.size = size
    }

    static func decode(_ reader: inout XDRReader) throws(XDRError) -> AttributeChange {
        var change = AttributeChange()
        if try reader.bool() { change.mode = try reader.uint32() }
        if try reader.bool() { _ = try reader.uint32() }
        if try reader.bool() { _ = try reader.uint32() }
        if try reader.bool() { change.size = try reader.uint64() }
        change.accessed = try TimeChange.decode(&reader)
        change.modified = try TimeChange.decode(&reader)
        return change
    }
}

public struct DirectoryEntry: Sendable, Equatable {
    public let name: String
    public let handle: Data
    public let attributes: NFSAttributes
}

public struct VolumeSpace: Sendable, Equatable {
    public let totalBytes: UInt64
    public let freeBytes: UInt64
    public let availableBytes: UInt64
    public let totalFiles: UInt64
    public let freeFiles: UInt64
}
