import Foundation
import GafferDomain

public enum BridgeTone: Equatable, Sendable {
    case idle, info, positive, warning, negative
}

extension BridgeModel {
    public var statusTitle: String {
        switch state {
        case .off, .stopped(.user): String(appLocalized: "Off")
        case .looking: String(appLocalized: "Looking for your Mac")
        case .pairing: String(appLocalized: "Allow this Mac?")
        case .serving(let mac): String(appLocalized: "Serving to \(mac.name)")
        case .pausedForTake: String(appLocalized: "Paused while recording")
        case .stopped(.ssdRemoved):
            String(appLocalized: "The SSD came off. The Mac lost the drive.")
        case .stopped(.systemEnded): String(appLocalized: "The bridge stopped. Turn it on again.")
        }
    }

    public var statusDetail: String {
        switch state {
        case .off, .stopped:
            String(
                appLocalized:
                    "The Mac opens the SSD over the network, like a drive. Nothing is copied to the Mac."
            )
        case .looking, .pairing:
            String(appLocalized: "Open Gaffer on the Mac. This iPhone shows up there by name.")
        case .serving:
            String(appLocalized: "The Mac has the SSD open in ~/GafferSSD.")
        case .pausedForTake:
            String(appLocalized: "The Mac waits and picks up again when the take stops.")
        }
    }

    public var tone: BridgeTone {
        switch state {
        case .off, .stopped(.user): .idle
        case .looking, .pairing: .info
        case .serving: .positive
        case .pausedForTake: .warning
        case .stopped: .negative
        }
    }

    public var statusSymbol: String {
        switch state {
        case .off, .stopped(.user): "desktopcomputer"
        case .looking: "dot.radiowaves.left.and.right"
        case .pairing: "lock.shield"
        case .serving: "externaldrive.connected.to.line.below"
        case .pausedForTake: "pause.circle"
        case .stopped: "exclamationmark.triangle"
        }
    }

    public var switchFooter: String {
        if !isOn, !isSSDConnected {
            return String(appLocalized: "Connect the SSD to serve it to the Mac.")
        }
        if !isOn, folderName == nil {
            return String(appLocalized: "Choose the SSD folder to serve it to the Mac.")
        }
        guard isOn else {
            return String(appLocalized: "Turned on, Gaffer serves the SSD until you stop it.")
        }
        if runsInBackground {
            return String(
                appLocalized:
                    "You can leave Gaffer. The bridge keeps going in a Live Activity, where you can stop it."
            )
        }
        return String(appLocalized: "Keep Gaffer open while the Mac edits. The screen stays on.")
    }

    public var macValue: String {
        mac?.name ?? String(appLocalized: "None yet")
    }

    public var addressValue: String {
        mac?.address ?? address ?? "—"
    }

    public var pairingCodeSpoken: String {
        (pairing?.code ?? "").map(String.init).joined(separator: " ")
    }

    public var settingsValue: String {
        switch state {
        case .off, .stopped: String(appLocalized: "Off")
        case .looking: String(appLocalized: "Looking")
        case .pairing: String(appLocalized: "Pairing")
        case .serving: String(appLocalized: "On")
        case .pausedForTake: String(appLocalized: "Paused")
        }
    }

    public var networkName: String {
        switch network {
        case .wifi: String(appLocalized: "Wi-Fi")
        case .hotspot: String(appLocalized: "Personal Hotspot")
        case .cable: String(appLocalized: "Cable")
        case .none: String(appLocalized: "No network")
        }
    }

    public var speedText: String { BridgeActivityText.speed(meter.bytesPerSecond) }

    public var totalText: String { BridgeActivityText.total(meter.bytesTransferred) }

    public var strangerTitle: String? {
        stranger.map { String(appLocalized: "A Mac at \($0) tried to connect") }
    }

    public var pairingMessage: String {
        guard let pairing else { return "" }
        return String(
            appLocalized:
                "\(pairing.macName) at \(pairing.address) wants to open the SSD. Check that the Mac shows the same code."
        )
    }

    public static func spacedCode(_ code: String) -> String {
        guard code.count == PairingCode.length else { return code }
        let middle = code.index(code.startIndex, offsetBy: PairingCode.length / 2)
        return "\(code[..<middle]) \(code[middle...])"
    }

    public static func fraction(of bytesPerSecond: Double) -> Double {
        min(max(bytesPerSecond / SpeedScale.maximum, 0), 1)
    }
}

public enum SpeedScale {
    public static let maximum = 120_000_000.0
    public static let mark = BridgeConstants.proResHQ4K25BytesPerSecond
    public static var markFraction: Double { mark / maximum }
}
