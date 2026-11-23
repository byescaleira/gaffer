import SwiftUI

extension EnvironmentValues {
    @Entry public var open: GafferDestination = .init { _, _ in }
    @Entry public var close: CloseAction = .init {}
    @Entry public var navigationSection: AppSection = .home
}
