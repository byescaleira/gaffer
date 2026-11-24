import FeatureCamera
import GafferCapture
import GafferDomain

@MainActor
final class LocatedMains: MainsResolving {
    private let locator: any MainsLocating
    private let isUndetermined: @MainActor () -> Bool

    init(locator: any MainsLocating, isUndetermined: @escaping @MainActor () -> Bool) {
        self.locator = locator
        self.isUndetermined = isUndetermined
    }

    convenience init() {
        let provider = LocationCoordinateProvider()
        self.init(
            locator: MainsLocator(provider: provider),
            isUndetermined: { provider.isUndetermined })
    }

    var needsPermission: Bool { isUndetermined() }

    func resolve() async -> MainsResolution {
        if isUndetermined() { await locator.requestAuthorization() }
        let (frequency, source) = await locator.resolve(manual: nil)
        return MainsResolution(frequency: frequency, source: source)
    }
}
