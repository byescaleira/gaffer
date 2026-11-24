import FeatureCore
import Foundation
import GafferCapture
import GafferDomain

extension CameraModel {
    public var checkRows: [PreflightRow] {
        [ssdRow, audioRow, temperatureRow, batteryRow, mainsRow]
    }

    public var profileRow: PreflightRow {
        PreflightRow(
            kind: .profile, title: Self.codecName(profile.codec),
            detail: "Apple Log 2 · 4K · \(profile.framesPerSecond) fps", value: "", tone: .neutral,
            action: nil)
    }

    public var takeRows: [PreflightRow] {
        guard let take = activeTake else { return [] }
        let file = "\(take.name.fileStem).mov"
        let left = storage(for: take.destination).map {
            Self.duration(minutes: $0.minutesLeft(profile: take.profile))
        }
        return [
            PreflightRow(
                kind: .file, title: String(appLocalized: "File"), detail: "", value: file,
                tone: .neutral, action: nil),
            PreflightRow(
                kind: .space,
                title: take.destination == .externalSSD
                    ? String(appLocalized: "Left on the SSD")
                    : String(appLocalized: "Left on the iPhone"),
                detail: "", value: left ?? Self.missing, tone: .neutral, action: nil),
            temperatureRow,
        ]
    }

    public var takeStartedAt: Date? { activeTake?.startedAt }

    public func elapsedText(at date: Date) -> String {
        guard let start = activeTake?.startedAt else { return Self.timecode(0) }
        return Self.timecode(max(0, Int(date.timeIntervalSince(start))))
    }

    static let missing = "—"

    private var checking: String { isOverdue ? String(appLocalized: "Checking…") : "" }

    private var pendingValue: String { isOverdue ? Self.missing : "" }

    private var ssdRow: PreflightRow {
        let title = String(appLocalized: "SSD")
        let detail = String(appLocalized: "Where the original records")
        guard storageChecked else {
            return PreflightRow(
                kind: .ssd, title: title, detail: checking, value: pendingValue, tone: .neutral,
                action: nil)
        }
        guard ssdConnected else {
            return PreflightRow(
                kind: .ssd, title: title, detail: detail,
                value: String(appLocalized: "Not connected"), tone: .warning, action: nil)
        }
        guard permissions.externalStorage else {
            return PreflightRow(
                kind: .ssd, title: title, detail: detail, value: String(appLocalized: "No access"),
                tone: .warning, action: .openSettings)
        }
        guard let storage = ssdStorage else {
            return PreflightRow(
                kind: .ssd, title: title, detail: checking, value: pendingValue, tone: .neutral,
                action: nil)
        }
        let minutes = storage.minutesLeft(profile: profile)
        let bytes = storage.freeBytes.formatted(.byteCount(style: .file).locale(.app))
        return PreflightRow(
            kind: .ssd, title: title, detail: detail,
            value: "\(bytes) · \(Self.duration(minutes: minutes))",
            tone: minutes < StorageStatus.lowSpaceMinutes ? .warning : .neutral, action: nil)
    }

    private var audioRow: PreflightRow {
        let title = String(appLocalized: "Audio")
        let detail = String(appLocalized: "48 kHz")
        if !permissions.microphone {
            guard microphoneAsked else {
                return PreflightRow(
                    kind: .audio, title: title, detail: detail,
                    value: String(appLocalized: "Asked on the first take"), tone: .neutral,
                    action: nil)
            }
            return PreflightRow(
                kind: .audio, title: title, detail: detail,
                value: String(appLocalized: "No access"),
                tone: .warning, action: .openSettings)
        }
        guard let audioSignal else {
            return PreflightRow(
                kind: .audio, title: title, detail: checking, value: pendingValue, tone: .neutral,
                action: nil)
        }
        return PreflightRow(
            kind: .audio, title: title, detail: detail,
            value: audioSignal ? String(appLocalized: "OK") : String(appLocalized: "No signal"),
            tone: audioSignal ? .neutral : .warning, action: nil)
    }

    private var temperatureRow: PreflightRow {
        let (value, tone): (String, CameraTone) =
            switch thermal {
            case .nominal, .fair: (String(appLocalized: "Normal"), .neutral)
            case .serious: (String(appLocalized: "Hot"), .warning)
            case .critical: (String(appLocalized: "Too hot"), .negative)
            }
        return PreflightRow(
            kind: .temperature, title: String(appLocalized: "Temperature"),
            detail: String(appLocalized: "iPhone"), value: value, tone: tone, action: nil)
    }

    private var batteryRow: PreflightRow {
        let title = String(appLocalized: "Battery")
        guard let level = context.batteryLevel() else {
            return PreflightRow(
                kind: .battery, title: title, detail: checking, value: pendingValue,
                tone: .neutral, action: nil)
        }
        let percent = (Double(level) / 100).formatted(.percent.locale(.app))
        return PreflightRow(
            kind: .battery, title: title, detail: String(appLocalized: "iPhone"),
            value: percent, tone: .neutral, action: nil)
    }

    private var mainsRow: PreflightRow {
        let detail =
            switch mains.source {
            case .location: String(appLocalized: "From your location")
            case .timeZone: String(appLocalized: "From your time zone")
            case .manual: String(appLocalized: "Chosen in Settings")
            }
        return PreflightRow(
            kind: .mains, title: String(appLocalized: "Mains"), detail: detail,
            value: "\(mains.frequency.hertz) Hz", tone: .neutral, action: nil)
    }

    static func codecName(_ codec: ProResCodec) -> String {
        switch codec {
        case .hq: "ProRes 422 HQ"
        case .standard: "ProRes 422"
        case .lt: "ProRes 422 LT"
        }
    }
}
