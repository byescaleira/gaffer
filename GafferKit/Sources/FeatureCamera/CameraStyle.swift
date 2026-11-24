import GafferDesignSystem
import SwiftUI

enum CameraMetrics {
    static let recordingBorder: CGFloat = 3
    static let shutter: CGFloat = .badgeXL + .spaceS
    static let shutterRing: CGFloat = 3
    static let meterHeight: CGFloat = .spaceL
    static let histogramHeight: CGFloat = .badgeS
    static let focusMarker: CGFloat = .badgeXL
    static let columnTop: CGFloat = .badgeXL + .spaceXL
    static let narrowPanel: CGFloat = .readableColumn / 3
}

extension CameraTone {
    func color(tint: Color) -> Color {
        switch self {
        case .neutral: .secondary
        case .positive: .positive
        case .cyan: .info
        case .warning: .warning
        case .negative: .negative
        case .tint: tint
        }
    }
}
