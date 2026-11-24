import Foundation

public struct ExposureDecision: Equatable, Sendable {
    public let iso: Float
    public let shutterDenominator: Int
    public let offsetStops: Float

    public static let toleranceStops: Float = 0.5
    public static let smallestChangeStops: Float = 1.0 / 6.0
    public static let smoothing: Float = 0.35
    public static let fastestShutterDenominator = 8000

    public init(iso: Float, shutterDenominator: Int, offsetStops: Float) {
        self.iso = iso
        self.shutterDenominator = shutterDenominator
        self.offsetStops = offsetStops
    }

    public static func requiredISO(
        currentISO: Float, targetOffset: Float, compensation: Float = 0, shutterRatio: Float = 1
    ) -> Float {
        currentISO * shutterRatio * pow(2, compensation - targetOffset)
    }

    public static func smoothed(previous: Float?, reading: Float) -> Float {
        guard let previous else { return reading }
        return previous + (reading - previous) * smoothing
    }

    public static func decide(
        requiredISO: Float, minimumISO: Float, maximumISO: Float, baseShutterDenominator: Int,
        fastestShutterDenominator: Int = ExposureDecision.fastestShutterDenominator
    ) -> ExposureDecision {
        let maximum = max(minimumISO, maximumISO)
        let iso = min(max(requiredISO, minimumISO), maximum)
        let offset = log2(iso / requiredISO)
        guard offset >= toleranceStops else {
            return ExposureDecision(
                iso: iso, shutterDenominator: baseShutterDenominator, offsetStops: offset)
        }
        let fastest = max(baseShutterDenominator, fastestShutterDenominator)
        let wanted = Float(baseShutterDenominator) * pow(2, offset)
        let shutter = Int(min(wanted, Float(fastest)).rounded())
        let residual = offset - log2(Float(shutter) / Float(baseShutterDenominator))
        return ExposureDecision(iso: iso, shutterDenominator: shutter, offsetStops: residual)
    }

    public static func shouldApply(
        currentISO: Float, targetISO: Float, currentShutterDenominator: Int,
        targetShutterDenominator: Int
    ) -> Bool {
        let isoChange = abs(log2(targetISO / currentISO))
        let shutterChange = abs(
            log2(Float(targetShutterDenominator) / Float(currentShutterDenominator)))
        return isoChange >= smallestChangeStops || shutterChange >= smallestChangeStops
    }
}
