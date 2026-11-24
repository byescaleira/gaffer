import Darwin
import Foundation
import Network

public enum ShareAddresses {
    static let skippedInterfaces = ["lo", "pdp_ip", "utun", "ipsec", "awdl", "llw", "ap"]

    public static func current() -> [String] {
        var list: UnsafeMutablePointer<ifaddrs>?
        guard getifaddrs(&list) == 0, let first = list else { return [] }
        defer { freeifaddrs(list) }
        var hosts: [String] = []
        for pointer in sequence(first: first, next: { $0.pointee.ifa_next }) {
            let entry = pointer.pointee
            let name = String(decoding: bytes(entry.ifa_name), as: UTF8.self)
            guard let address = entry.ifa_addr, address.pointee.sa_family == UInt8(AF_INET),
                entry.ifa_flags & UInt32(IFF_UP) != 0,
                !skippedInterfaces.contains(where: { name.hasPrefix($0) })
            else { continue }
            var host = [CChar](repeating: 0, count: Int(NI_MAXHOST))
            guard
                getnameinfo(
                    address, socklen_t(address.pointee.sa_len), &host, socklen_t(host.count),
                    nil, 0, NI_NUMERICHOST) == 0
            else { continue }
            hosts.append(
                String(
                    decoding: host.prefix { $0 != 0 }.map { UInt8(bitPattern: $0) }, as: UTF8.self))
        }
        return hosts
    }

    public static let hotspotPrefix = "172.20.10."

    public static func hotspotFirst(_ hosts: [String]) -> [String] {
        hosts.filter { $0.hasPrefix(hotspotPrefix) } + hosts.filter { !$0.hasPrefix(hotspotPrefix) }
    }

    public static func isLocal(peer: NWEndpoint, local: NWEndpoint?) -> Bool {
        guard case .hostPort(let host, _) = peer else { return false }
        var localHost: NWEndpoint.Host?
        if case .hostPort(let value, _)? = local { localHost = value }
        return isLocal(peer: host, local: localHost)
    }

    public static func isLocal(peer: NWEndpoint.Host, local: NWEndpoint.Host?) -> Bool {
        switch peer {
        case .ipv4(let address):
            return isPrivate(address)
        case .ipv6(let address):
            if address.isLoopback || address.isLinkLocal { return true }
            if let mapped = address.asIPv4 { return isPrivate(mapped) }
            let bytes = [UInt8](address.rawValue)
            if let first = bytes.first, first & 0xFE == 0xFC { return true }
            guard case .ipv6(let own)? = local else { return false }
            return bytes.prefix(8) == [UInt8](own.rawValue).prefix(8)
        default:
            return false
        }
    }

    private static func isPrivate(_ address: IPv4Address) -> Bool {
        let bytes = [UInt8](address.rawValue)
        guard bytes.count == 4 else { return false }
        switch (bytes[0], bytes[1]) {
        case (127, _), (10, _), (192, 168), (169, 254): return true
        case (172, 16...31): return true
        default: return false
        }
    }

    private static func bytes(_ name: UnsafeMutablePointer<CChar>) -> [UInt8] {
        var result: [UInt8] = []
        var cursor = name
        while cursor.pointee != 0 {
            result.append(UInt8(bitPattern: cursor.pointee))
            cursor += 1
        }
        return result
    }
}
