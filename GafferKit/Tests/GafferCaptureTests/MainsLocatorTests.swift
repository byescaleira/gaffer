import Foundation
import GafferDomain
import Testing

@testable import GafferCapture

@MainActor
final class FakeCoordinateProvider: CoordinateProviding {
    var isAuthorized: Bool
    var result: MainsCoordinate?
    private(set) var authorizationRequests = 0
    private(set) var coordinateRequests = 0

    init(isAuthorized: Bool, result: MainsCoordinate?) {
        self.isAuthorized = isAuthorized
        self.result = result
    }

    func requestAuthorization() async { authorizationRequests += 1 }

    func coordinate() async -> MainsCoordinate? {
        coordinateRequests += 1
        return result
    }
}

@MainActor
struct MainsLocatorTests {
    let tokyo = TimeZone(identifier: "Asia/Tokyo") ?? .gmt
    let lisbon = TimeZone(identifier: "Europe/Lisbon") ?? .gmt

    @Test func osakaResolvesSixtyHertzFromTheLocation() async {
        let provider = FakeCoordinateProvider(
            isAuthorized: true, result: MainsCoordinate(latitude: 34.69, longitude: 135.5))
        let locator = MainsLocator(provider: provider, timeZone: { tokyo })
        let (mains, source) = await locator.resolve(manual: nil)
        #expect(mains == .hz60)
        #expect(source == .location)
    }

    @Test func tokyoResolvesFiftyHertzFromTheLocation() async {
        let provider = FakeCoordinateProvider(
            isAuthorized: true, result: MainsCoordinate(latitude: 35.68, longitude: 139.69))
        let locator = MainsLocator(provider: provider, timeZone: { tokyo })
        let (mains, source) = await locator.resolve(manual: nil)
        #expect(mains == .hz50)
        #expect(source == .location)
    }

    @Test func deniedLocationFallsBackToTheTimeZone() async {
        let provider = FakeCoordinateProvider(
            isAuthorized: false, result: MainsCoordinate(latitude: 34.69, longitude: 135.5))
        let locator = MainsLocator(provider: provider, timeZone: { tokyo })
        let (mains, source) = await locator.resolve(manual: nil)
        #expect(mains == .hz50)
        #expect(source == .timeZone)
        #expect(provider.coordinateRequests == 0)
    }

    @Test func failedReadingFallsBackToTheTimeZone() async {
        let provider = FakeCoordinateProvider(isAuthorized: true, result: nil)
        let locator = MainsLocator(provider: provider, timeZone: { lisbon })
        let (mains, source) = await locator.resolve(manual: nil)
        #expect(mains == .hz50)
        #expect(source == .timeZone)
    }

    @Test func manualChoiceWinsWithoutReadingTheLocation() async {
        let provider = FakeCoordinateProvider(
            isAuthorized: true, result: MainsCoordinate(latitude: 35.68, longitude: 139.69))
        let locator = MainsLocator(provider: provider, timeZone: { tokyo })
        let (mains, source) = await locator.resolve(manual: .hz60)
        #expect(mains == .hz60)
        #expect(source == .manual)
        #expect(provider.coordinateRequests == 0)
    }

    @Test func readsTheLocationOncePerLaunch() async {
        let provider = FakeCoordinateProvider(
            isAuthorized: true, result: MainsCoordinate(latitude: 34.69, longitude: 135.5))
        let locator = MainsLocator(provider: provider, timeZone: { tokyo })
        _ = await locator.resolve(manual: nil)
        let (mains, source) = await locator.resolve(manual: nil)
        #expect(mains == .hz60)
        #expect(source == .location)
        #expect(provider.coordinateRequests == 1)
    }

    @Test func forwardsTheAuthorizationRequest() async {
        let provider = FakeCoordinateProvider(isAuthorized: false, result: nil)
        let locator = MainsLocator(provider: provider, timeZone: { lisbon })
        await locator.requestAuthorization()
        #expect(provider.authorizationRequests == 1)
    }
}
