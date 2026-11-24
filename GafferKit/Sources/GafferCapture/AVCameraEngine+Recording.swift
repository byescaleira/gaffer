import Foundation
import GafferDomain

#if os(iOS) && !targetEnvironment(simulator)
    @preconcurrency import AVFoundation
#else
    import AVFoundation
#endif

enum TakeStop {
    static func interruption(errorCode: Int?, requested: TakeInterruption?, ssdGone: Bool)
        -> TakeInterruption?
    {
        if let requested { return requested }
        if ssdGone { return .ssdRemoved }
        switch errorCode {
        case AVError.Code.maximumFileSizeReached.rawValue, AVError.Code.diskFull.rawValue:
            return .diskFull
        default:
            return nil
        }
    }
}

#if os(iOS) && !targetEnvironment(simulator)
    struct ActiveTake {
        let name: TakeName
        let destination: RecordingDestination
        let target: TakeTarget
        let locked: LockedSettings
        let audio: Bool
        let ssd: String?
        var startedAt: Date?
        var interruption: TakeInterruption?
    }

    extension AVCameraEngine {
        public func startRecording(name: TakeName, destination: RecordingDestination)
            async throws -> LockedSettings
        {
            guard take == nil, !isStarting, !isConfiguring, let device else {
                throw CameraError.recordingFailed
            }
            isStarting = true
            defer { isStarting = false }
            if destination == .iPhone,
                CaptureFormatRules.needsSSD(framesPerSecond: profile.framesPerSecond)
            {
                throw CameraError.formatUnavailable
            }
            guard let storage = await storage(destination: destination) else {
                throw CameraError.recordingFailed
            }
            guard storage.minutesLeft(profile: profile) >= StorageStatus.noSpaceMinutes else {
                throw CameraError.noSpace
            }
            let target = try reserveTarget(name: name, destination: destination)
            let locked = await lock(device)
            setControlsEnabled(false)
            sampler.setPaused(true)
            movieOutput.maxRecordedFileSize = storage.maximumFileSize
            applyCaptureRotation()
            take = ActiveTake(
                name: name, destination: destination, target: target, locked: locked,
                audio: hasAudio, ssd: destination == .externalSSD ? ssdIdentity() : nil)
            try await withCheckedThrowingContinuation {
                (continuation: CheckedContinuation<Void, any Error>) in
                startContinuation = continuation
                movieOutput.startRecording(to: target.movie, recordingDelegate: self)
            }
            return locked
        }

        public func stopRecording() async throws -> TakeResult {
            guard take != nil, stopContinuation == nil, startContinuation == nil else {
                throw CameraError.recordingFailed
            }
            return try await withCheckedThrowingContinuation { continuation in
                stopContinuation = continuation
                if movieOutput.isRecording { movieOutput.stopRecording() }
            }
        }

        func interrupt(_ reason: TakeInterruption?) {
            guard var current = take else { return }
            if current.interruption == nil {
                current.interruption = reason
                take = current
            }
            if movieOutput.isRecording { movieOutput.stopRecording() }
        }

        func lock(_ device: AVCaptureDevice) async -> LockedSettings {
            let decision = exposureDecision(for: device)
            let balance = whiteBalance(of: device)
            let format = device.activeFormat
            let iso = min(max(decision.iso, format.minISO), format.maxISO)
            let duration = CMTime(value: 1, timescale: CMTimeScale(decision.shutterDenominator))
            if (try? device.lockForConfiguration()) != nil {
                await withCheckedContinuation { (continuation: CheckedContinuation<Void, Never>) in
                    device.setExposureModeCustom(duration: duration, iso: iso) { _ in
                        continuation.resume()
                    }
                    device.setWhiteBalanceModeLocked(with: balance.gains)
                    device.unlockForConfiguration()
                }
            }
            return LockedSettings(
                iso: iso, shutterDenominator: decision.shutterDenominator, kelvin: balance.kelvin,
                tint: balance.tint, exposureBias: device.exposureTargetBias, lens: lens)
        }

        func unlock() {
            guard let device, (try? device.lockForConfiguration()) != nil else { return }
            if device.isExposureModeSupported(.continuousAutoExposure) {
                device.exposureMode = .continuousAutoExposure
            }
            if device.isWhiteBalanceModeSupported(.continuousAutoWhiteBalance) {
                device.whiteBalanceMode = .continuousAutoWhiteBalance
            }
            device.unlockForConfiguration()
        }

        func applyCaptureRotation() {
            guard let angle = previewView.captureRotationAngle,
                let connection = movieOutput.connection(with: .video),
                connection.isVideoRotationAngleSupported(angle)
            else { return }
            connection.videoRotationAngle = angle
        }

        func recordingStarted(at date: Date) {
            guard var current = take else { return }
            current.startedAt = date
            take = current
            startContinuation?.resume()
            startContinuation = nil
        }

        func recordingFinished(duration: Double, bytes: Int64, errorCode: Int?) {
            guard let current = take else { return }
            take = nil
            unlock()
            setControlsEnabled(true)
            sampler.setPaused(false)
            smoothedISO = nil
            if let start = startContinuation {
                startContinuation = nil
                for url in current.target.scoped { url.stopAccessingSecurityScopedResource() }
                start.resume(throwing: CameraError.recordingFailed)
                stopContinuation?.resume(throwing: CameraError.recordingFailed)
                stopContinuation = nil
                return
            }
            let ssdGone = current.destination == .externalSSD && ssdIdentity() != current.ssd
            let interruption = TakeStop.interruption(
                errorCode: errorCode, requested: current.interruption, ssdGone: ssdGone)
            let target = settle(current.target, name: current.name)
            sidecarTargets[target.movie] = target
            let elapsed = current.startedAt.map { Date().timeIntervalSince($0) } ?? 0
            let result = TakeResult(
                name: current.name, movieURL: target.movie,
                durationSeconds: duration > 0 ? duration : elapsed, bytes: bytes,
                destination: current.destination, audio: current.audio,
                interruption: interruption)
            if let stop = stopContinuation {
                stopContinuation = nil
                stop.resume(returning: result)
            } else {
                yield(.recordingFinished(result))
            }
        }
    }

    extension AVCameraEngine: AVCaptureFileOutputRecordingDelegate {
        nonisolated public func fileOutput(
            _ output: AVCaptureFileOutput, didStartRecordingTo fileURL: URL,
            from connections: [AVCaptureConnection]
        ) {
            let date = Date()
            Task { @MainActor in self.recordingStarted(at: date) }
        }

        nonisolated public func fileOutput(
            _ output: AVCaptureFileOutput, didFinishRecordingTo outputFileURL: URL,
            from connections: [AVCaptureConnection], error: (any Error)?
        ) {
            let duration = output.recordedDuration.seconds
            let size = output.recordedFileSize
            let attributes = try? FileManager.default.attributesOfItem(
                atPath: outputFileURL.path())
            let bytes = size > 0 ? size : (attributes?[.size] as? Int64 ?? 0)
            let code = error.map { ($0 as NSError).code }
            Task { @MainActor in
                self.recordingFinished(
                    duration: duration.isFinite ? duration : 0, bytes: bytes, errorCode: code)
            }
        }
    }
#endif
