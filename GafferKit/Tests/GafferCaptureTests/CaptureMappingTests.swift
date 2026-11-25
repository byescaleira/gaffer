import AVFoundation
import Foundation
import GafferDomain
import Testing

@testable import GafferCapture

struct CaptureMappingTests {
    #if !os(visionOS)
        @Test(arguments: [
            (ProResCodec.hq, AVVideoCodecType.proRes422HQ),
            (.standard, .proRes422),
            (.lt, .proRes422LT),
        ])
        func codecMapsToTheVideoCodecType(codec: ProResCodec, expected: AVVideoCodecType) {
            #expect(codec.videoCodecType == expected)
        }
    #endif

    @Test(arguments: [
        (Lens.mm13, CameraKind.ultraWide, 1.0),
        (.mm24, .wide, 1.0),
        (.mm48, .wide, 2.0),
        (.mm100, .telephoto, 1.0),
        (.mm200, .telephoto, 2.0),
    ])
    func lensMapsToCameraAndZoom(lens: Lens, kind: CameraKind, zoom: Double) {
        #expect(lens.cameraKind == kind)
        #expect(lens.zoomFactor == zoom)
    }

    @Test func pickerTitlesAreInMillimeters() {
        #expect(
            Lens.allCases.map(\.pickerTitle) == ["13 mm", "24 mm", "48 mm", "100 mm", "200 mm"])
    }

    @Test(arguments: [
        (ProcessInfo.ThermalState.nominal, ThermalLevel.nominal),
        (.fair, .fair),
        (.serious, .serious),
        (.critical, .critical),
    ])
    func thermalStateMapsToThermalLevel(state: ProcessInfo.ThermalState, level: ThermalLevel) {
        #expect(ThermalLevel(state) == level)
    }

    @Test(arguments: [
        (AVAuthorizationStatus.authorized, CameraAuthorization.authorized),
        (.notDetermined, .notDetermined),
        (.denied, .denied),
        (.restricted, .denied),
    ])
    func authorizationStatusMaps(status: AVAuthorizationStatus, expected: CameraAuthorization) {
        #expect(CameraAuthorization(status) == expected)
    }

    @Test func slowMotionNeedsTheSSDAboveThirtyFrames() {
        #expect(!CaptureFormatRules.needsSSD(framesPerSecond: 25))
        #expect(!CaptureFormatRules.needsSSD(framesPerSecond: 30))
        #expect(CaptureFormatRules.needsSSD(framesPerSecond: 48))
        #expect(CaptureFormatRules.needsSSD(framesPerSecond: 50))
        #expect(CaptureFormatRules.needsSSD(framesPerSecond: 60))
    }

    @Test func audioSettingsAskForLinearPCMAt48kHz() {
        let settings = CaptureFormatRules.audioSettings(
            from: [AVFormatIDKey: kAudioFormatMPEG4AAC, AVEncoderBitRateKey: 128_000],
            supported: [AVFormatIDKey, AVSampleRateKey, AVNumberOfChannelsKey])
        #expect(settings[AVFormatIDKey] as? AudioFormatID == kAudioFormatLinearPCM)
        #expect(settings[AVSampleRateKey] as? Double == 48_000)
        #expect(settings[AVEncoderBitRateKey] == nil)
        #expect(settings[AVLinearPCMBitDepthKey] == nil)
    }

    @Test func meterShutterComesFromTheExposureDuration() {
        #expect(MeterRules.shutterDenominator(seconds: 1.0 / 50) == 50)
        #expect(MeterRules.shutterDenominator(seconds: 1.0 / 8000) == 8000)
        #expect(MeterRules.shutterDenominator(seconds: 0) == 1)
    }

    @Test func audioSignalNeedsAChannelAboveTheThreshold() {
        #expect(!MeterRules.hasSignal(decibels: []))
        #expect(!MeterRules.hasSignal(decibels: [-80, -60]))
        #expect(MeterRules.hasSignal(decibels: [-80, -20]))
        #expect(MeterRules.hasSignal(decibels: [-55]))
    }

    @Test func aShortSilenceKeepsTheAudioSignal() {
        #expect(!MeterRules.heldSignal(lastHeard: nil, now: 10))
        #expect(MeterRules.heldSignal(lastHeard: 10, now: 12.9))
        #expect(!MeterRules.heldSignal(lastHeard: 10, now: 13))
    }

    @Test func interruptionFollowsTheStopReason() {
        let full = AVError.Code.maximumFileSizeReached.rawValue
        let disk = AVError.Code.diskFull.rawValue
        #expect(TakeStop.interruption(errorCode: nil, requested: nil, ssdGone: false) == nil)
        #expect(TakeStop.interruption(errorCode: full, requested: nil, ssdGone: false) == .diskFull)
        #expect(TakeStop.interruption(errorCode: disk, requested: nil, ssdGone: false) == .diskFull)
        #expect(TakeStop.interruption(errorCode: -1, requested: nil, ssdGone: true) == .ssdRemoved)
        #expect(
            TakeStop.interruption(errorCode: full, requested: .tooHot, ssdGone: true) == .tooHot)
    }
}
