import SwiftUI

#if canImport(UIKit)
    import UIKit
#elseif canImport(AppKit)
    import AppKit
#endif

extension Color {
    public static let enxameTint = Color(
        light: 0xCC134F, dark: 0xFF6A84, lightHighContrast: 0xA4043C, darkHighContrast: 0xFF9EAA)
    public static let enxameCyan = Color(
        light: 0x037A84, dark: 0x2AD5E5, lightHighContrast: 0x055B63, darkHighContrast: 0x4AE9F9)
    public static let enxamePositive = Color(
        light: 0x067F5C, dark: 0x51DAA7, lightHighContrast: 0x045D42, darkHighContrast: 0x68EEBA)
    public static let enxameNegative = Color(
        light: 0xBD3403, dark: 0xFE7550, lightHighContrast: 0x982700, darkHighContrast: 0xFFA289)
    public static let enxameWarning = Color(
        light: 0xA45E02, dark: 0xFEA754, lightHighContrast: 0x7B4501, darkHighContrast: 0xFFC38F)
    public static let enxamePro = Color(
        light: 0x8C6A05, dark: 0xF9C647, lightHighContrast: 0x684E00, darkHighContrast: 0xFFD986)
    public static let enxameNeutral2 = Color(light: 0xF9F9FA, dark: 0x121214)

    init(light: UInt32, dark: UInt32) {
        self.init(light: light, dark: dark, lightHighContrast: light, darkHighContrast: dark)
    }

    init(light: UInt32, dark: UInt32, lightHighContrast: UInt32, darkHighContrast: UInt32) {
        #if canImport(UIKit)
            self.init(
                uiColor: UIColor {
                    let high = $0.accessibilityContrast == .high
                    let value =
                        $0.userInterfaceStyle == .dark
                        ? (high ? darkHighContrast : dark) : (high ? lightHighContrast : light)
                    return UIColor(rgb: value)
                })
        #elseif canImport(AppKit)
            self.init(
                nsColor: NSColor(name: nil) {
                    switch $0.bestMatch(from: [
                        .accessibilityHighContrastDarkAqua, .accessibilityHighContrastAqua,
                        .darkAqua, .aqua,
                    ]) {
                    case .darkAqua: NSColor(rgb: dark)
                    case .accessibilityHighContrastAqua: NSColor(rgb: lightHighContrast)
                    case .accessibilityHighContrastDarkAqua: NSColor(rgb: darkHighContrast)
                    default: NSColor(rgb: light)
                    }
                })
        #else
            self.init(rgb: light)
        #endif
    }
}

#if canImport(UIKit)
    extension UIColor {
        convenience init(rgb: UInt32) {
            self.init(
                red: CGFloat((rgb >> 16) & 255) / 255, green: CGFloat((rgb >> 8) & 255) / 255,
                blue: CGFloat(rgb & 255) / 255, alpha: 1)
        }
    }
#elseif canImport(AppKit)
    extension NSColor {
        convenience init(rgb: UInt32) {
            self.init(
                srgbRed: CGFloat((rgb >> 16) & 255) / 255, green: CGFloat((rgb >> 8) & 255) / 255,
                blue: CGFloat(rgb & 255) / 255, alpha: 1)
        }
    }
#endif
