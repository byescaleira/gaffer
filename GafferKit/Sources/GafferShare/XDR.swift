import Foundation

public enum XDRError: Error, Equatable, Sendable {
    case truncated
    case tooLong
}

public struct XDRWriter: Sendable {
    public private(set) var data = Data()

    public init() {}

    public mutating func uint32(_ value: UInt32) {
        withUnsafeBytes(of: value.bigEndian) { data.append(contentsOf: $0) }
    }

    public mutating func int32(_ value: Int32) {
        uint32(UInt32(bitPattern: value))
    }

    public mutating func uint64(_ value: UInt64) {
        withUnsafeBytes(of: value.bigEndian) { data.append(contentsOf: $0) }
    }

    public mutating func bool(_ value: Bool) {
        uint32(value ? 1 : 0)
    }

    public mutating func fixed(_ bytes: Data) {
        data.append(bytes)
        pad(bytes.count)
    }

    public mutating func opaque(_ bytes: Data) {
        uint32(UInt32(bytes.count))
        fixed(bytes)
    }

    public mutating func string(_ value: String) {
        opaque(Data(value.utf8))
    }

    public mutating func append(_ other: XDRWriter) {
        data.append(other.data)
    }

    private mutating func pad(_ count: Int) {
        let padding = (4 - count % 4) % 4
        if padding > 0 { data.append(contentsOf: [UInt8](repeating: 0, count: padding)) }
    }
}

public struct XDRReader: Sendable {
    private let data: Data
    public private(set) var offset: Int

    public init(_ data: Data) {
        self.data = data
        offset = data.startIndex
    }

    public var remaining: Int { data.endIndex - offset }

    public mutating func uint32() throws(XDRError) -> UInt32 {
        let bytes = try take(4)
        return bytes.reduce(0) { $0 << 8 | UInt32($1) }
    }

    public mutating func int32() throws(XDRError) -> Int32 {
        Int32(bitPattern: try uint32())
    }

    public mutating func uint64() throws(XDRError) -> UInt64 {
        let bytes = try take(8)
        return bytes.reduce(0) { $0 << 8 | UInt64($1) }
    }

    public mutating func bool() throws(XDRError) -> Bool {
        try uint32() != 0
    }

    public mutating func fixed(_ count: Int) throws(XDRError) -> Data {
        let bytes = try take(count)
        _ = try take((4 - count % 4) % 4)
        return bytes
    }

    public mutating func opaque(limit: Int = 1 << 22) throws(XDRError) -> Data {
        let count = Int(try uint32())
        guard count <= limit else { throw .tooLong }
        return try fixed(count)
    }

    public mutating func string(limit: Int = 1024) throws(XDRError) -> String {
        String(decoding: try opaque(limit: limit), as: UTF8.self)
    }

    private mutating func take(_ count: Int) throws(XDRError) -> Data {
        guard count >= 0, remaining >= count else { throw .truncated }
        let slice = data[offset..<offset + count]
        offset += count
        return Data(slice)
    }
}
