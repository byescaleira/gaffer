#if os(macOS)
    import Foundation
    import GafferDomain

    public struct ControlLineBuffer: Sendable {
        public static let maximumLineLength = 64 * 1024

        public enum Failure: Error, Equatable {
            case lineTooLong
        }

        private var pending = Data()

        public init() {}

        public mutating func append(_ data: Data) throws -> [ControlMessage] {
            pending.append(data)
            var messages: [ControlMessage] = []
            while let newline = pending.firstIndex(of: 0x0A) {
                let line = pending[pending.startIndex..<newline]
                pending = Data(pending[pending.index(after: newline)...])
                guard !line.isEmpty, let message = try? ControlMessage.decode(line: Data(line))
                else { continue }
                messages.append(message)
            }
            guard pending.count <= Self.maximumLineLength else { throw Failure.lineTooLong }
            return messages
        }
    }
#endif
