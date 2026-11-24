import Foundation
import GafferDomain

extension Lens {
    var pickerTitle: String { "\(millimeters) mm" }
}

#if os(iOS) && !targetEnvironment(simulator)
    @preconcurrency import AVFoundation

    extension AVCameraEngine {
        public func select(lens: Lens) async throws {
            guard take == nil, !isStarting, !isConfiguring else {
                throw CameraError.recordingFailed
            }
            if let device, device.deviceType == lens.cameraKind.deviceType {
                try device.lockForConfiguration()
                device.ramp(
                    toVideoZoomFactor: min(
                        CGFloat(lens.zoomFactor), device.activeFormat.videoMaxZoomFactor),
                    withRate: ControlRules.zoomRampRate)
                device.unlockForConfiguration()
            } else {
                try await configureSession(lens: lens)
                await applyBias()
            }
            self.lens = lens
            syncPicker()
        }

        func configureControls() {
            guard lensPicker == nil, session.supportsControls else { return }
            let lenses = Lens.allCases
            let picker = AVCaptureIndexPicker(
                String(appLocalized: "Focal length"), symbolName: "camera.aperture",
                localizedIndexTitles: lenses.map(\.pickerTitle))
            picker.setActionQueue(.main) { [weak self] index in
                MainActor.assumeIsolated { self?.pickerSelected(index) }
            }
            session.beginConfiguration()
            if session.canAddControl(picker) { session.addControl(picker) }
            session.setControlsDelegate(self, queue: .main)
            session.commitConfiguration()
            lensPicker = picker
        }

        func syncPicker() {
            guard let index = Lens.allCases.firstIndex(of: lens) else { return }
            lensPicker?.selectedIndex = index
        }

        func setControlsEnabled(_ isEnabled: Bool) {
            lensPicker?.isEnabled = isEnabled
        }

        func pickerSelected(_ index: Int) {
            let lenses = Lens.allCases
            guard lenses.indices.contains(index), lenses[index] != lens else { return }
            let selected = lenses[index]
            Task {
                do {
                    try await select(lens: selected)
                    yield(.lensSelected(selected))
                } catch {
                    syncPicker()
                }
            }
        }
    }

    enum ControlRules {
        static let zoomRampRate: Float = 8
    }

    extension AVCameraEngine: AVCaptureSessionControlsDelegate {
        nonisolated public func sessionControlsDidBecomeActive(_ session: AVCaptureSession) {}

        nonisolated public func sessionControlsWillEnterFullscreenAppearance(
            _ session: AVCaptureSession
        ) {}

        nonisolated public func sessionControlsWillExitFullscreenAppearance(
            _ session: AVCaptureSession
        ) {}

        nonisolated public func sessionControlsDidBecomeInactive(_ session: AVCaptureSession) {}
    }
#endif
