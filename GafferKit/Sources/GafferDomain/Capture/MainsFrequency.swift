import Foundation

public enum MainsFrequency: Int, Codable, Sendable, CaseIterable {
    case hz50 = 50
    case hz60 = 60

    public static let fiftyHertzInTheAmericas: Set<String> = [
        "America/Argentina", "America/Buenos_Aires", "America/Cordoba", "America/Mendoza",
        "America/Santiago", "America/Punta_Arenas", "America/Montevideo", "America/Asuncion",
        "America/La_Paz", "America/Cayenne", "America/Paramaribo",
    ]

    public static let sixtyHertzOutsideTheAmericas: Set<String> = [
        "Asia/Seoul", "Asia/Taipei", "Asia/Manila", "Asia/Riyadh", "Pacific/Honolulu",
    ]

    public static let japanTimeZone = "Asia/Tokyo"
    public static let japanFiftyHertzFromLongitude = 138.5

    public init(timeZone: TimeZone) {
        let identifier = timeZone.identifier
        if identifier.hasPrefix("America/") {
            let isFifty = Self.fiftyHertzInTheAmericas.contains { identifier.hasPrefix($0) }
            self = isFifty ? .hz50 : .hz60
        } else if Self.sixtyHertzOutsideTheAmericas.contains(identifier) {
            self = .hz60
        } else {
            self = .hz50
        }
    }

    public init(latitude: Double, longitude: Double, timeZone: TimeZone) {
        guard timeZone.identifier == Self.japanTimeZone, latitude.isFinite else {
            self.init(timeZone: timeZone)
            return
        }
        self = longitude >= Self.japanFiftyHertzFromLongitude ? .hz50 : .hz60
    }

    public var hertz: Int { rawValue }
}

public enum MainsSource: String, Codable, Sendable, CaseIterable {
    case location
    case timeZone
    case manual
}
