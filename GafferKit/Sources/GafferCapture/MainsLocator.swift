import CoreLocation
import Foundation
import GafferDomain

public struct MainsCoordinate: Equatable, Sendable {
    public let latitude: Double
    public let longitude: Double

    public init(latitude: Double, longitude: Double) {
        self.latitude = latitude
        self.longitude = longitude
    }
}

@MainActor
public protocol CoordinateProviding: AnyObject {
    var isAuthorized: Bool { get }
    func requestAuthorization() async
    func coordinate() async -> MainsCoordinate?
}

@MainActor
public protocol MainsLocating: AnyObject {
    func resolve(manual: MainsFrequency?) async -> (MainsFrequency, MainsSource)
    func requestAuthorization() async
}

@MainActor
public final class MainsLocator: MainsLocating {
    private let provider: any CoordinateProviding
    private let timeZone: @MainActor () -> TimeZone
    private var located: MainsFrequency?

    public init(
        provider: any CoordinateProviding = LocationCoordinateProvider(),
        timeZone: @escaping @MainActor () -> TimeZone = { .current }
    ) {
        self.provider = provider
        self.timeZone = timeZone
    }

    public func requestAuthorization() async {
        await provider.requestAuthorization()
    }

    public func resolve(manual: MainsFrequency?) async -> (MainsFrequency, MainsSource) {
        if let manual { return (manual, .manual) }
        if let located { return (located, .location) }
        let zone = timeZone()
        guard provider.isAuthorized, let coordinate = await provider.coordinate() else {
            return (MainsFrequency(timeZone: zone), .timeZone)
        }
        let mains = MainsFrequency(
            latitude: coordinate.latitude, longitude: coordinate.longitude, timeZone: zone)
        located = mains
        return (mains, .location)
    }
}

@MainActor
public final class LocationCoordinateProvider: NSObject, CoordinateProviding {
    private let manager = CLLocationManager()
    private var authorizationWaiters: [CheckedContinuation<Void, Never>] = []
    private var coordinateWaiters: [CheckedContinuation<MainsCoordinate?, Never>] = []

    override public init() {
        super.init()
        manager.desiredAccuracy = kCLLocationAccuracyReduced
        manager.delegate = self
    }

    public var isAuthorized: Bool {
        switch manager.authorizationStatus {
        case .authorizedAlways, .authorizedWhenInUse: true
        default: false
        }
    }

    public var isUndetermined: Bool {
        manager.authorizationStatus == .notDetermined
    }

    public func requestAuthorization() async {
        guard isUndetermined else { return }
        await withCheckedContinuation { continuation in
            authorizationWaiters.append(continuation)
            manager.requestWhenInUseAuthorization()
        }
    }

    public func coordinate() async -> MainsCoordinate? {
        guard isAuthorized else { return nil }
        return await withCheckedContinuation { continuation in
            coordinateWaiters.append(continuation)
            if coordinateWaiters.count == 1 { manager.requestLocation() }
        }
    }

    private func authorizationChanged() {
        guard manager.authorizationStatus != .notDetermined else { return }
        let waiters = authorizationWaiters
        authorizationWaiters = []
        for waiter in waiters { waiter.resume() }
    }

    private func finish(with coordinate: MainsCoordinate?) {
        let waiters = coordinateWaiters
        coordinateWaiters = []
        for waiter in waiters { waiter.resume(returning: coordinate) }
    }
}

extension LocationCoordinateProvider: CLLocationManagerDelegate {
    nonisolated public func locationManagerDidChangeAuthorization(_ manager: CLLocationManager) {
        MainActor.assumeIsolated { authorizationChanged() }
    }

    nonisolated public func locationManager(
        _ manager: CLLocationManager, didUpdateLocations locations: [CLLocation]
    ) {
        let coordinate = locations.last.map {
            MainsCoordinate(latitude: $0.coordinate.latitude, longitude: $0.coordinate.longitude)
        }
        MainActor.assumeIsolated { finish(with: coordinate) }
    }

    nonisolated public func locationManager(
        _ manager: CLLocationManager, didFailWithError error: any Error
    ) {
        MainActor.assumeIsolated { finish(with: nil) }
    }
}
