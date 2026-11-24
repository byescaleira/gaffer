import Foundation
import GafferDomain

public struct MainsResolution: Equatable, Sendable {
    public let frequency: MainsFrequency
    public let source: MainsSource

    public init(frequency: MainsFrequency, source: MainsSource) {
        self.frequency = frequency
        self.source = source
    }
}

@MainActor
public protocol MainsResolving: AnyObject {
    var needsPermission: Bool { get }
    func resolve() async -> MainsResolution
}

@MainActor
public final class TimeZoneMains: MainsResolving {
    private let timeZone: TimeZone

    public init(timeZone: TimeZone = .current) {
        self.timeZone = timeZone
    }

    public var needsPermission: Bool { false }

    public func resolve() async -> MainsResolution {
        MainsResolution(frequency: MainsFrequency(timeZone: timeZone), source: .timeZone)
    }
}
