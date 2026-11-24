import Foundation
import GafferDomain

#if os(iOS) && !targetEnvironment(simulator)
    @preconcurrency import AVFoundation
#else
    import AVFoundation
#endif

enum CameraKind: Equatable, Sendable {
    case ultraWide
    case wide
    case telephoto
}

extension Lens {
    var cameraKind: CameraKind {
        switch self {
        case .mm13: .ultraWide
        case .mm24, .mm48: .wide
        case .mm100, .mm200: .telephoto
        }
    }

    var zoomFactor: Double {
        switch self {
        case .mm13, .mm24, .mm100: 1
        case .mm48, .mm200: 2
        }
    }
}

#if !os(visionOS)
    extension ProResCodec {
        var videoCodecType: AVVideoCodecType {
            switch self {
            case .hq: .proRes422HQ
            case .standard: .proRes422
            case .lt: .proRes422LT
            }
        }
    }
#endif

enum CaptureFormatRules {
    static let slowMotionNeedsSSDAbove = 30
    static let sampleRate = 48_000.0

    static func needsSSD(framesPerSecond: Int) -> Bool {
        framesPerSecond > slowMotionNeedsSSDAbove
    }

    static func audioSettings(from current: [String: Any], supported: [String]) -> [String: Any] {
        var settings = current
        settings[AVFormatIDKey] = kAudioFormatLinearPCM
        settings[AVSampleRateKey] = sampleRate
        settings[AVLinearPCMIsFloatKey] = false
        settings[AVLinearPCMIsBigEndianKey] = false
        settings[AVLinearPCMIsNonInterleaved] = false
        settings[AVLinearPCMBitDepthKey] = 24
        settings[AVEncoderBitRateKey] = nil
        settings[AVEncoderBitRatePerChannelKey] = nil
        settings[AVEncoderBitRateStrategyKey] = nil
        settings[AVEncoderAudioQualityKey] = nil
        let allowed = Set(supported)
        return settings.filter { allowed.contains($0.key) }
    }
}

#if os(iOS) && !targetEnvironment(simulator)
    extension CameraKind {
        var deviceType: AVCaptureDevice.DeviceType {
            switch self {
            case .ultraWide: .builtInUltraWideCamera
            case .wide: .builtInWideAngleCamera
            case .telephoto: .builtInTelephotoCamera
            }
        }
    }

    struct CaptureParts: @unchecked Sendable {
        let session: AVCaptureSession
        let movieOutput: AVCaptureMovieFileOutput
        let frameOutput: AVCaptureVideoDataOutput
    }

    struct CaptureRequest: Sendable {
        let lens: Lens
        let profile: RecordingProfile
        let microphone: Bool
    }

    struct CaptureSetup: @unchecked Sendable {
        let device: AVCaptureDevice
        let audio: Bool
    }

    extension AVCameraEngine {
        nonisolated static func camera(for lens: Lens) -> AVCaptureDevice? {
            AVCaptureDevice.default(lens.cameraKind.deviceType, for: .video, position: .back)
        }

        nonisolated static func format(for device: AVCaptureDevice, framesPerSecond: Int)
            -> AVCaptureDevice.Format?
        {
            let target = Double(framesPerSecond)
            return device.formats.first { format in
                let size = CMVideoFormatDescriptionGetDimensions(format.formatDescription)
                return Int(size.width) == RecordingProfile.width
                    && Int(size.height) == RecordingProfile.height
                    && format.supportedColorSpaces.contains(.appleLog2)
                    && format.videoSupportedFrameRateRanges.contains {
                        $0.minFrameRate <= target && target <= $0.maxFrameRate
                    }
            }
        }

        nonisolated static func supportsAppleLog2() -> Bool {
            guard let camera = camera(for: .mm24) else { return false }
            return camera.formats.contains { $0.supportedColorSpaces.contains(.appleLog2) }
        }

        nonisolated static func lenses(framesPerSecond: Int) -> [Lens] {
            Lens.allCases.filter { lens in
                camera(for: lens).flatMap { format(for: $0, framesPerSecond: framesPerSecond) }
                    != nil
            }
        }

        nonisolated static func configure(_ parts: CaptureParts, request: CaptureRequest) throws
            -> CaptureSetup
        {
            guard supportsAppleLog2() else { throw CameraError.noAppleLog2 }
            guard let camera = camera(for: request.lens),
                let format = format(
                    for: camera, framesPerSecond: request.profile.framesPerSecond)
            else { throw CameraError.formatUnavailable }
            let session = parts.session
            session.beginConfiguration()
            let audio: Bool
            do {
                try attach(camera, to: parts)
                audio = attachMicrophone(request.microphone, to: session)
                try attachOutputs(parts)
                try apply(format, to: camera, request: request)
            } catch {
                session.commitConfiguration()
                throw error
            }
            session.commitConfiguration()
            try applyOutputSettings(parts.movieOutput, codec: request.profile.codec)
            return CaptureSetup(device: camera, audio: audio)
        }

        nonisolated static func attach(_ camera: AVCaptureDevice, to parts: CaptureParts) throws {
            let session = parts.session
            session.automaticallyConfiguresCaptureDeviceForWideColor = false
            session.sessionPreset = .inputPriority
            let videoInputs = session.inputs.compactMap { $0 as? AVCaptureDeviceInput }
                .filter { $0.device.hasMediaType(.video) }
            if videoInputs.contains(where: { $0.device == camera }) { return }
            for input in videoInputs { session.removeInput(input) }
            let input = try AVCaptureDeviceInput(device: camera)
            guard session.canAddInput(input) else { throw CameraError.formatUnavailable }
            session.addInput(input)
        }

        nonisolated static func attachMicrophone(_ allowed: Bool, to session: AVCaptureSession)
            -> Bool
        {
            let audioInputs = session.inputs.compactMap { $0 as? AVCaptureDeviceInput }
                .filter { $0.device.hasMediaType(.audio) }
            guard allowed else {
                for input in audioInputs { session.removeInput(input) }
                return false
            }
            if !audioInputs.isEmpty { return true }
            guard let microphone = AVCaptureDevice.default(for: .audio),
                let input = try? AVCaptureDeviceInput(device: microphone),
                session.canAddInput(input)
            else { return false }
            session.addInput(input)
            return true
        }

        nonisolated static func attachOutputs(_ parts: CaptureParts) throws {
            let session = parts.session
            if !session.outputs.contains(parts.movieOutput) {
                guard session.canAddOutput(parts.movieOutput) else {
                    throw CameraError.formatUnavailable
                }
                session.addOutput(parts.movieOutput)
            }
            if !session.outputs.contains(parts.frameOutput),
                session.canAddOutput(parts.frameOutput)
            {
                session.addOutput(parts.frameOutput)
            }
        }

        nonisolated static func apply(
            _ format: AVCaptureDevice.Format, to camera: AVCaptureDevice, request: CaptureRequest
        ) throws {
            try camera.lockForConfiguration()
            defer { camera.unlockForConfiguration() }
            camera.activeFormat = format
            camera.activeColorSpace = .appleLog2
            let frame = CMTime(value: 1, timescale: CMTimeScale(request.profile.framesPerSecond))
            camera.activeVideoMinFrameDuration = frame
            camera.activeVideoMaxFrameDuration = frame
            if camera.isFocusModeSupported(.continuousAutoFocus) {
                camera.focusMode = .continuousAutoFocus
            }
            if camera.isExposureModeSupported(.continuousAutoExposure) {
                camera.exposureMode = .continuousAutoExposure
            }
            if camera.isWhiteBalanceModeSupported(.continuousAutoWhiteBalance) {
                camera.whiteBalanceMode = .continuousAutoWhiteBalance
            }
            camera.videoZoomFactor = min(
                CGFloat(request.lens.zoomFactor), camera.activeFormat.videoMaxZoomFactor)
        }

        nonisolated static func applyOutputSettings(
            _ output: AVCaptureMovieFileOutput, codec: ProResCodec
        ) throws {
            guard let video = output.connection(with: .video),
                output.availableVideoCodecTypes.contains(codec.videoCodecType)
            else { throw CameraError.formatUnavailable }
            output.setOutputSettings([AVVideoCodecKey: codec.videoCodecType], for: video)
            guard let audio = output.connection(with: .audio) else { return }
            let settings = CaptureFormatRules.audioSettings(
                from: output.outputSettings(for: audio),
                supported: output.supportedOutputSettingsKeys(for: audio))
            guard settings[AVFormatIDKey] != nil else { return }
            output.setOutputSettings(settings, for: audio)
        }
    }
#endif
