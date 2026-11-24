import Foundation

public struct MeterReading: Equatable, Sendable {
    public var shutterDenominator: Int?
    public var iso: Float?
    public var kelvin: Int?
    public var targetOffset: Float?
    public var histogram: [Float]

    public static let empty = MeterReading()

    public init(
        shutterDenominator: Int? = nil, iso: Float? = nil, kelvin: Int? = nil,
        targetOffset: Float? = nil, histogram: [Float] = []
    ) {
        self.shutterDenominator = shutterDenominator
        self.iso = iso
        self.kelvin = kelvin
        self.targetOffset = targetOffset
        self.histogram = histogram
    }

    public var isEmpty: Bool {
        shutterDenominator == nil && iso == nil && kelvin == nil && targetOffset == nil
    }

    public var isComplete: Bool {
        shutterDenominator != nil && iso != nil && kelvin != nil && targetOffset != nil
    }
}

public enum Histogram {
    public static let binCount = 64

    public static func bins(luma: [UInt8], count: Int = Histogram.binCount) -> [Float] {
        guard count > 0 else { return [] }
        var counts = [Int](repeating: 0, count: count)
        for value in luma {
            counts[min(count - 1, Int(value) * count / 256)] += 1
        }
        guard let peak = counts.max(), peak > 0 else {
            return [Float](repeating: 0, count: count)
        }
        return counts.map { Float($0) / Float(peak) }
    }
}

public enum Lens: Int, Codable, Sendable, CaseIterable, Identifiable {
    case mm13 = 13
    case mm24 = 24
    case mm48 = 48
    case mm100 = 100
    case mm200 = 200

    public var id: Int { rawValue }

    public var millimeters: Int { rawValue }
}
