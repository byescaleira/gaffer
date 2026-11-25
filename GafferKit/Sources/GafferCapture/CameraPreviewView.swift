#if os(iOS) && !targetEnvironment(simulator)
    @preconcurrency import AVFoundation
    import AVKit
    import SwiftUI
    import UIKit

    final class CameraPreviewUIView: UIView {
        var onPrimaryAction: (@MainActor () -> Void)?
        private var coordinator: AVCaptureDevice.RotationCoordinator?
        private var observation: NSKeyValueObservation?

        override class var layerClass: AnyClass { AVCaptureVideoPreviewLayer.self }

        var previewLayer: AVCaptureVideoPreviewLayer {
            guard let layer = layer as? AVCaptureVideoPreviewLayer else {
                preconditionFailure("The layer class is AVCaptureVideoPreviewLayer.")
            }
            return layer
        }

        var captureRotationAngle: CGFloat? {
            coordinator?.videoRotationAngleForHorizonLevelCapture
        }

        override init(frame: CGRect) {
            super.init(frame: frame)
            previewLayer.videoGravity = .resizeAspect
            addInteraction(
                AVCaptureEventInteraction(
                    primary: { [weak self] event in self?.handle(event) },
                    secondary: { [weak self] event in self?.handle(event) }))
        }

        @available(*, unavailable)
        required init?(coder: NSCoder) {
            fatalError("CameraPreviewUIView is not used from storyboards.")
        }

        func follow(_ device: AVCaptureDevice) {
            let coordinator = AVCaptureDevice.RotationCoordinator(
                device: device, previewLayer: previewLayer)
            self.coordinator = coordinator
            applyPreviewRotation(coordinator.videoRotationAngleForHorizonLevelPreview)
            observation = coordinator.observe(\.videoRotationAngleForHorizonLevelPreview) {
                [weak self] coordinator, _ in
                let angle = coordinator.videoRotationAngleForHorizonLevelPreview
                MainActor.assumeIsolated { self?.applyPreviewRotation(angle) }
            }
        }

        private func applyPreviewRotation(_ angle: CGFloat) {
            guard let connection = previewLayer.connection,
                connection.isVideoRotationAngleSupported(angle)
            else { return }
            connection.videoRotationAngle = angle
        }

        private func handle(_ event: AVCaptureEvent) {
            guard event.phase == .ended else { return }
            onPrimaryAction?()
        }
    }

    struct CameraPreviewView: UIViewRepresentable {
        let view: CameraPreviewUIView

        func makeUIView(context: Context) -> CameraPreviewUIView { view }

        func updateUIView(_ uiView: CameraPreviewUIView, context: Context) {
            let gravity: AVLayerVideoGravity =
                context.environment.previewFillsFrame ? .resizeAspectFill : .resizeAspect
            if uiView.previewLayer.videoGravity != gravity {
                uiView.previewLayer.videoGravity = gravity
            }
        }
    }
#endif
