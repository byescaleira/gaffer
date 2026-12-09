#if os(macOS)
    import Foundation
    import GafferDomain

    public struct ShellCommand: Equatable, Sendable {
        public static let mountNFS = "/sbin/mount_nfs"
        public static let unmount = "/sbin/umount"

        public let executable: String
        public let arguments: [String]

        public init(executable: String, arguments: [String]) {
            self.executable = executable
            self.arguments = arguments
        }

        public static func mount(host: String, port: Int, exportPath: String, at mountPoint: URL)
            -> ShellCommand
        {
            let options = "\(BridgeConstants.mountOptions),port=\(port),mountport=\(port)"
            return ShellCommand(
                executable: mountNFS,
                arguments: [
                    "-o", options, "\(host):\(exportPath)", mountPoint.plainPath,
                ])
        }

        public static func unmount(_ mountPoint: URL, force: Bool) -> ShellCommand {
            let path = mountPoint.plainPath
            return ShellCommand(executable: unmount, arguments: force ? ["-f", path] : [path])
        }
    }

    public enum BridgeHost {
        public static func isAcceptable(_ host: String) -> Bool {
            let parts = host.split(separator: ".", omittingEmptySubsequences: false)
            guard parts.count == 4 else { return false }
            let octets = parts.compactMap { UInt8($0) }
            guard octets.count == 4 else { return false }
            return octets[0] != 127 && octets[0] != 0
        }

        public static func sanitized(_ description: String) -> String {
            String(description.split(separator: "%").first ?? "")
        }
    }
#endif
