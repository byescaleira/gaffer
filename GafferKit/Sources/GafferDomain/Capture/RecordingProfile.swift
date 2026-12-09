import Foundation

public enum ProResCodec: String, Codable, Sendable, CaseIterable {
    case hq
    case standard
    case lt

    public var megabitsPerSecond4K30: Double {
        switch self {
        case .hq: 707
        case .standard: 471
        case .lt: 328
        }
    }
}

public enum FrameRate: Int, Codable, Sendable, CaseIterable {
    case fps24 = 24
    case fps25 = 25
    case fps30 = 30

    public var framesPerSecond: Int { rawValue }

    public var slowMotionFramesPerSecond: Int { rawValue * 2 }

    public static func standard(for mains: MainsFrequency) -> FrameRate {
        mains == .hz50 ? .fps25 : .fps30
    }
}

public struct RecordingProfile: Equatable, Hashable, Codable, Sendable {
    public static let width = 3840
    public static let height = 2160
    public static let referenceFramesPerSecond = 29.97
    public static let bytesPerMegabit = 125_000.0

    public var codec: ProResCodec
    public var frameRate: FrameRate
    public var slowMotion: Bool

    public init(codec: ProResCodec = .hq, frameRate: FrameRate, slowMotion: Bool = false) {
        self.codec = codec
        self.frameRate = frameRate
        self.slowMotion = slowMotion
    }

    public static func standard(for mains: MainsFrequency) -> RecordingProfile {
        RecordingProfile(frameRate: .standard(for: mains))
    }

    public var framesPerSecond: Int {
        slowMotion ? frameRate.slowMotionFramesPerSecond : frameRate.framesPerSecond
    }

    public var bytesPerSecond: Double {
        codec.megabitsPerSecond4K30 * Double(framesPerSecond) / Self.referenceFramesPerSecond
            * Self.bytesPerMegabit
    }
}

public enum ShutterRule {
    public static func denominator(mains: MainsFrequency, frameRate: FrameRate, slowMotion: Bool)
        -> Int
    {
        let base = max(mains.hertz, frameRate.framesPerSecond)
        return slowMotion ? base * 2 : base
    }
}
