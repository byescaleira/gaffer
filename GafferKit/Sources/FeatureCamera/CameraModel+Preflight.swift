import FeatureCore
import Foundation
import GafferCapture
import GafferDomain

extension CameraModel {
    public var preflightInput: PreflightInput {
        PreflightInput(
            camera: permissions.camera, microphoneAllowed: permissions.microphone,
            externalStorageAllowed: permissions.externalStorage,
            ssdConnected: storageChecked ? ssdConnected : true,
            recordOnIPhoneAccepted: storageChecked ? recordOnIPhoneAccepted : true,
            storage: storageChecked ? storage(for: destination) : nil, profile: profile,
            thermal: thermal, audioSignal: audioSignal ?? true)
    }

    public var blocksRecording: Bool {
        guard canRecord else { return true }
        guard !isRecording, let storage = storage(for: destination) else { return false }
        return storage.minutesLeft(profile: profile) < StorageStatus.noSpaceMinutes
    }

    public func storage(for destination: RecordingDestination) -> StorageStatus? {
        switch destination {
        case .externalSSD: ssdStorage
        case .iPhone: iPhoneStorage
        }
    }

    public func perform(noticeAction action: NoticeAction) async {
        switch action {
        case .recordOnIPhone:
            recordOnIPhoneAccepted = true
            eventNotice = nil
            noSpaceTapped = false
            await applyProfile()
        case .useProRes422:
            settings.codec = .standard
            eventNotice = nil
            stoppedForSpace = false
            await applyProfile()
        case .acknowledge:
            if let notice { acknowledge(notice) }
        case .openSettings:
            settingsRequests += 1
        }
        refreshNotice()
    }

    public func acknowledge(_ notice: PreflightNotice) {
        if eventNotice == notice {
            eventNotice = nil
            stoppedForSpace = false
        } else if notice == .hot, thermal == .serious {
            hotAcknowledged = true
        }
        refreshNotice()
    }

    func refreshStorage() async {
        ssdStorage = ssdConnected ? await engine.storage(destination: .externalSSD) : nil
        iPhoneStorage = await engine.storage(destination: .iPhone)
        storageChecked = true
        refreshNotice()
    }

    func refreshNotice() {
        guard !phase.isUnavailable, capabilities != nil else {
            notice = nil
            return
        }
        if let eventNotice {
            notice = eventNotice
            return
        }
        if noSpaceTapped, !blocksRecording { noSpaceTapped = false }
        notice =
            noSpaceTapped
            ? .noSpace
            : PreflightNotice.current(for: preflightInput, acknowledgedHot: hotAcknowledged)
    }

    public var noticeContent: NoticeContent? {
        guard let notice else { return nil }
        switch notice {
        case .cameraDenied:
            return NoticeContent(
                title: String(appLocalized: "No camera access"),
                message: String(appLocalized: "Allow the camera for Gaffer in iPhone Settings."),
                symbol: "video.slash", tone: .warning, action: .openSettings,
                actionTitle: String(appLocalized: "Open iPhone Settings"))
        case .externalStorageDenied:
            return NoticeContent(
                title: String(appLocalized: "SSD access is off"),
                message: String(
                    appLocalized:
                        "Allow external storage in Settings. Recording continues on the iPhone."
                ),
                symbol: "externaldrive.badge.xmark", tone: .warning, action: .openSettings,
                actionTitle: String(appLocalized: "Open Settings"))
        case .noSSD(let minutes):
            return NoticeContent(
                title: String(appLocalized: "Connect the SSD"), message: noSSDMessage(minutes),
                symbol: "externaldrive.badge.plus", tone: .warning, action: .recordOnIPhone,
                actionTitle: String(appLocalized: "Record on iPhone"))
        case .noSpace:
            return NoticeContent(
                title: String(appLocalized: "No space left to record"),
                message: String(appLocalized: "Free up space or connect another SSD."),
                symbol: "externaldrive.badge.exclamationmark", tone: .warning,
                action: destination == .externalSSD ? .recordOnIPhone : nil,
                actionTitle: destination == .externalSSD
                    ? String(appLocalized: "Record on iPhone") : nil)
        case .lowSpace(let minutes):
            return lowSpaceContent(minutes)
        case .hot:
            return hotContent
        case .noAudio:
            return NoticeContent(
                title: String(appLocalized: "No audio"),
                message: String(
                    appLocalized: "No signal from the microphone. The take records without sound."),
                symbol: "mic.slash", tone: .warning, action: nil, actionTitle: nil)
        case .ssdRemovedMidTake(let seconds):
            return NoticeContent(
                title: String(appLocalized: "The SSD came off mid-take"),
                message: String(appLocalized: "Take saved up to \(Self.timecode(seconds))"),
                symbol: "externaldrive.badge.xmark", tone: .negative, action: .recordOnIPhone,
                actionTitle: String(appLocalized: "Record on iPhone"))
        case .tooHotStopped:
            return NoticeContent(
                title: String(appLocalized: "The iPhone got too hot"),
                message: String(appLocalized: "Take saved. Let it cool down."),
                symbol: "thermometer.high", tone: .negative, action: .acknowledge,
                actionTitle: String(appLocalized: "Got it"))
        }
    }

    private func noSSDMessage(_ minutes: Int) -> String {
        settings.codec == .hq
            ? String(
                appLocalized:
                    "Without it, ProRes HQ records on the iPhone: about \(minutes) min fit.")
            : String(
                appLocalized:
                    "Without it, the take records on the iPhone: about \(minutes) min fit.")
    }

    private var hotContent: NoticeContent {
        let critical = thermal == .critical
        return NoticeContent(
            title: String(appLocalized: "The iPhone is hot"),
            message: String(
                appLocalized:
                    "Pause between takes. If it gets hotter, Gaffer stops and saves the take."),
            symbol: "thermometer.high", tone: critical ? .negative : .warning,
            action: critical ? nil : .acknowledge,
            actionTitle: critical ? nil : String(appLocalized: "Got it"))
    }

    private func lowSpaceContent(_ minutes: Int) -> NoticeContent {
        let canSwitch = settings.codec == .hq
        let title =
            stoppedForSpace
            ? String(appLocalized: "Low space")
            : destination == .externalSSD
                ? String(appLocalized: "\(minutes) min left on the SSD")
                : String(appLocalized: "\(minutes) min left on the iPhone")
        let message =
            stoppedForSpace
            ? String(appLocalized: "Take saved. Free up space before the next take.")
            : canSwitch
                ? String(appLocalized: "Switch to ProRes 422, which records about 1.5× longer.")
                : String(appLocalized: "Free up space before the next long take.")
        let action: NoticeAction? = canSwitch ? .useProRes422 : stoppedForSpace ? .acknowledge : nil
        let actionTitle: String? =
            switch action {
            case .useProRes422: String(appLocalized: "Use ProRes 422")
            case .acknowledge: String(appLocalized: "Got it")
            default: nil
            }
        return NoticeContent(
            title: title, message: message, symbol: "externaldrive.badge.exclamationmark",
            tone: .warning, action: action, actionTitle: actionTitle)
    }

    static func timecode(_ seconds: Int) -> String {
        Duration.seconds(seconds).formatted(.time(pattern: .hourMinuteSecond(padHourToLength: 2)))
    }

    static func duration(minutes: Int) -> String {
        guard minutes >= 60 else { return String(appLocalized: "\(minutes) min") }
        let rest = String(format: "%02d", minutes % 60)
        return String(appLocalized: "\(minutes / 60) h \(rest)")
    }
}
