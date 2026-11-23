import GafferDesignSystem
import SwiftUI
import Testing

#if canImport(UIKit)
    import UIKit
#elseif canImport(AppKit)
    import AppKit
#endif

private let tintCases: [(Bool, Bool, Int)] = [(false, false, 0xCC134F), (true, false, 0xFF6A84)]

#if canImport(UIKit)
    private let increasedContrastCases: [(Bool, Bool, Int)] = [
        (false, true, 0xA4043C), (true, true, 0xFF9EAA),
    ]
#else
    private let increasedContrastCases: [(Bool, Bool, Int)] = []
#endif

struct EnxameColorTests {
    @Test(arguments: tintCases + increasedContrastCases)
    func tintFollowsAppearanceAndIncreasedContrast(dark: Bool, high: Bool, expected: Int) {
        #expect(hex(Color.enxameTint, dark: dark, high: high) == expected)
    }

    @Test func semanticColorsUseTheEnxameRoles() {
        #expect(hex(Color.positive, dark: false, high: false) == 0x067F5C)
        #expect(hex(Color.negative, dark: true, high: false) == 0xFE7550)
        #expect(hex(Color.info, dark: true, high: false) == 0x2AD5E5)
        #expect(hex(Color.pro, dark: false, high: false) == 0x8C6A05)
    }

    #if canImport(UIKit)
        @Test func semanticColorsUseTheIncreasedContrastVariants() {
            #expect(hex(Color.warning, dark: false, high: true) == 0x7B4501)
            #expect(hex(Color.info, dark: true, high: true) == 0x4AE9F9)
        }
    #endif

    private func hex(_ color: Color, dark: Bool, high: Bool) -> Int {
        #if canImport(UIKit)
            let traits = UITraitCollection(traitsFrom: [
                UITraitCollection(userInterfaceStyle: dark ? .dark : .light),
                UITraitCollection(accessibilityContrast: high ? .high : .normal),
            ])
            var red: CGFloat = 0
            var green: CGFloat = 0
            var blue: CGFloat = 0
            var alpha: CGFloat = 0
            UIColor(color).resolvedColor(with: traits).getRed(
                &red, green: &green, blue: &blue, alpha: &alpha)
            return channels(red, green, blue)
        #elseif canImport(AppKit)
            let name: NSAppearance.Name = dark ? .darkAqua : .aqua
            var result = 0
            NSAppearance(named: name)?.performAsCurrentDrawingAppearance {
                let resolved = NSColor(color).usingColorSpace(.sRGB) ?? .clear
                result = channels(
                    resolved.redComponent, resolved.greenComponent, resolved.blueComponent)
            }
            return result
        #else
            return 0
        #endif
    }

    private func channels(_ red: CGFloat, _ green: CGFloat, _ blue: CGFloat) -> Int {
        let value = { (channel: CGFloat) in Int((channel * 255).rounded()) }
        return value(red) << 16 | value(green) << 8 | value(blue)
    }
}
