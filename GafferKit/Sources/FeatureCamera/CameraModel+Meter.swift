import FeatureCore
import Foundation
import GafferCapture
import GafferDomain

extension CameraModel {
    public static let meterRange: ClosedRange<Float> = -2...2
    public static let onTargetStops: Float = 1.0 / 6.0

    public var readouts: [Readout] {
        let locked = activeTake?.locked
        let shutter = locked?.shutterDenominator ?? reading.shutterDenominator
        let iso = locked?.iso ?? reading.iso
        let kelvin = locked?.kelvin ?? reading.kelvin
        let isLocked = locked != nil
        return [
            Readout(
                kind: .shutter, label: String(appLocalized: "SHUTTER"),
                value: shutter.map { "1/\($0)" } ?? pendingReading,
                accessibilityLabel: String(appLocalized: "Shutter"),
                accessibilityValue: shutter.map { String(appLocalized: "1/\($0) of a second") }
                    ?? notReadYet,
                isLocked: isLocked, isHighlighted: false),
            Readout(
                kind: .iso, label: String(appLocalized: "ISO"),
                value: iso.map { "\(Int($0.rounded()))" } ?? pendingReading,
                accessibilityLabel: String(appLocalized: "ISO"),
                accessibilityValue: iso.map { "\(Int($0.rounded()))" } ?? notReadYet,
                isLocked: isLocked, isHighlighted: !isLocked && exposureBias != 0),
            Readout(
                kind: .color, label: String(appLocalized: "COLOR"),
                value: kelvin.map { "\($0)K" } ?? pendingReading,
                accessibilityLabel: String(appLocalized: "Color"),
                accessibilityValue: kelvin.map { String(appLocalized: "\($0) kelvin") }
                    ?? notReadYet,
                isLocked: isLocked, isHighlighted: false),
        ]
    }

    public var chips: [CameraChip] {
        guard !isWaiting, !phase.isUnavailable else { return [] }
        var chips = [
            exposureChip, CameraChip(kind: .log, text: "LOG", tone: .neutral, pulses: false),
        ]
        if let status = statusChip { chips.append(status) }
        if thermal == .serious, hotAcknowledged {
            chips.append(
                CameraChip(
                    kind: .heat, text: String(appLocalized: "HOT"), tone: .warning, pulses: false))
        }
        if !permissions.microphone, microphoneAsked {
            chips.append(
                CameraChip(
                    kind: .audio, text: String(appLocalized: "NO AUDIO"), tone: .warning,
                    pulses: false))
        }
        return chips
    }

    public var chipTexts: [String] { chips.map(\.text) }

    public var bandCaption: String? {
        isWaiting || phase == .reading ? nil : String(appLocalized: "Auto exposure")
    }

    public var biasText: String {
        exposureBias.formatted(
            .number.precision(.fractionLength(1)).sign(strategy: .always(includingZero: false))
                .locale(.app))
    }

    public var rulerText: String {
        exposureBias == 0
            ? String(appLocalized: "Double-tap returns to auto")
            : String(appLocalized: "\(biasText) EV · double-tap returns to auto")
    }

    public var rulerPosition: Double {
        Double(
            (exposureBias - Self.biasRange.lowerBound)
                / (Self.biasRange.upperBound - Self.biasRange.lowerBound))
    }

    public var rulerAccessibilityValue: String {
        exposureBias == 0 ? String(appLocalized: "Auto") : String(appLocalized: "\(biasText) EV")
    }

    public var meterPosition: Double? {
        guard let offset = reading.targetOffset else { return nil }
        let clamped = min(max(offset, Self.meterRange.lowerBound), Self.meterRange.upperBound)
        return Double(
            (clamped - Self.meterRange.lowerBound)
                / (Self.meterRange.upperBound - Self.meterRange.lowerBound))
    }

    public var meterTone: CameraTone { exposureBias != 0 || phase == .reading ? .cyan : .neutral }

    public var meterAccessibilityValue: String {
        guard let offset = reading.targetOffset else { return notReadYet }
        guard abs(offset) >= Self.onTargetStops else { return String(appLocalized: "On target") }
        let text = offset.formatted(
            .number.precision(.fractionLength(1)).sign(strategy: .always()).locale(.app))
        return String(appLocalized: "\(text) EV")
    }

    public var histogram: [Float] {
        reading.histogram.isEmpty
            ? [Float](repeating: 0, count: Histogram.binCount) : reading.histogram
    }

    public var histogramAccessibilityValue: String {
        let total = reading.histogram.reduce(0, +)
        guard total > 0 else { return notReadYet }
        let weighted = reading.histogram.enumerated().reduce(Float(0)) {
            $0 + Float($1.offset) * $1.element
        }
        let mean = weighted / total / Float(max(reading.histogram.count - 1, 1))
        if mean < 1.0 / 3.0 { return String(appLocalized: "Mostly shadows") }
        if mean < 2.0 / 3.0 { return String(appLocalized: "Mostly midtones") }
        return String(appLocalized: "Mostly highlights")
    }

    public var focalChoices: [FocalChoice] {
        lenses.map {
            FocalChoice(
                millimeters: "\($0.millimeters)",
                accessibilityLabel: String(appLocalized: "\($0.millimeters) millimeters"),
                isSelected: $0 == lens, lens: $0)
        }
    }

    public var shutterLabel: String {
        isRecording ? String(appLocalized: "Stop") : String(appLocalized: "Record")
    }

    public var lastTakeLabel: String {
        guard let lastTake else { return String(appLocalized: "No takes yet") }
        return String(appLocalized: "Last take, \(lastTake.name.fileStem)")
    }

    private var exposureChip: CameraChip {
        if isRecording {
            return CameraChip(kind: .exposure, text: "REC", tone: .tint, pulses: false)
        }
        if phase == .reading {
            return CameraChip(
                kind: .exposure, text: String(appLocalized: "READING"), tone: .cyan, pulses: true)
        }
        guard exposureBias != 0 else {
            return CameraChip(
                kind: .exposure, text: String(appLocalized: "AUTO"), tone: .positive, pulses: false)
        }
        return CameraChip(
            kind: .exposure, text: String(appLocalized: "AUTO \(biasText)"), tone: .cyan,
            pulses: false)
    }

    private var statusChip: CameraChip? {
        guard phase == .ready || phase == .adjusting, notice == nil else { return nil }
        return CameraChip(
            kind: .status, text: String(appLocalized: "READY TO RECORD"), tone: .positive,
            pulses: false)
    }

    private var pendingReading: String { isOverdue ? Self.missing : "" }

    private var notReadYet: String { String(appLocalized: "Not read yet") }
}

extension CameraModel {
    public func recordingChipText(at date: Date) -> String {
        "REC \(elapsedText(at: date))"
    }
}
