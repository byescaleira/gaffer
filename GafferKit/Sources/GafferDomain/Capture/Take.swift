import Foundation

public struct TakeName: Equatable, Hashable, Codable, Sendable {
    public let reel: Int
    public let clip: Int

    public static let first = TakeName(reel: 1, clip: 1)

    public init(reel: Int, clip: Int) {
        self.reel = reel
        self.clip = clip
    }

    public var reelName: String { String(format: "A%03d", reel) }

    public var fileStem: String { String(format: "A%03d_C%03d", reel, clip) }

    public static func next(after previous: TakeName?, driveChanged: Bool) -> TakeName {
        guard let previous else { return .first }
        if driveChanged { return TakeName(reel: previous.reel + 1, clip: 1) }
        return TakeName(reel: previous.reel, clip: previous.clip + 1)
    }
}

public struct LockedSettings: Equatable, Codable, Sendable {
    public let iso: Float
    public let shutterDenominator: Int
    public let kelvin: Int
    public let tint: Float
    public let exposureBias: Float
    public let lens: Lens

    public init(
        iso: Float, shutterDenominator: Int, kelvin: Int, tint: Float, exposureBias: Float,
        lens: Lens
    ) {
        self.iso = iso
        self.shutterDenominator = shutterDenominator
        self.kelvin = kelvin
        self.tint = tint
        self.exposureBias = exposureBias
        self.lens = lens
    }
}

public struct TakeSidecar: Equatable, Codable, Sendable {
    public static let currentFormat = "gaffer.take.v1"
    public static let fileExtension = "json"

    public let format: String
    public let clip: String
    public let reel: String
    public let startedAt: Date
    public let durationSeconds: Double
    public let device: String
    public let lensMillimeters: Int
    public let codec: ProResCodec
    public let colorSpace: String
    public let width: Int
    public let height: Int
    public let framesPerSecond: Int
    public let slowMotion: Bool
    public let shutterDenominator: Int
    public let iso: Float
    public let kelvin: Int
    public let tint: Float
    public let exposureBias: Float
    public let mainsHertz: Int
    public let mainsSource: MainsSource
    public let audio: Bool

    public init(
        name: TakeName, startedAt: Date, durationSeconds: Double, device: String,
        profile: RecordingProfile, locked: LockedSettings, mains: MainsFrequency,
        mainsSource: MainsSource, audio: Bool
    ) {
        format = Self.currentFormat
        clip = name.fileStem
        reel = name.reelName
        self.startedAt = startedAt
        self.durationSeconds = durationSeconds
        self.device = device
        lensMillimeters = locked.lens.millimeters
        codec = profile.codec
        colorSpace = "appleLog2"
        width = RecordingProfile.width
        height = RecordingProfile.height
        framesPerSecond = profile.framesPerSecond
        slowMotion = profile.slowMotion
        shutterDenominator = locked.shutterDenominator
        iso = locked.iso
        kelvin = locked.kelvin
        tint = locked.tint
        exposureBias = locked.exposureBias
        mainsHertz = mains.hertz
        self.mainsSource = mainsSource
        self.audio = audio
    }

    public func encoded() throws -> Data {
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        encoder.dateEncodingStrategy = .iso8601
        return try encoder.encode(self)
    }

    public static func decode(_ data: Data) throws -> TakeSidecar {
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        return try decoder.decode(TakeSidecar.self, from: data)
    }
}
