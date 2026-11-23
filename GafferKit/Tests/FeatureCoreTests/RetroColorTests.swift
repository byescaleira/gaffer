import FeatureCore
import GafferDesignSystem
import SwiftUI
import Testing

struct RetroColorTests {
    @Test func magentaIsTheDefaultAndFirstChoice() {
        #expect(RetroColor.default == .magenta)
        #expect(RetroColor.allCases.first == .magenta)
        #expect(RetroColor.allCases.count == 27)
    }

    @Test func savedMagentaResolvesToTheAdaptiveEnxameTint() {
        #expect(RetroColor.color(for: RetroColor.default.hex) == .enxameTint)
        #expect(RetroColor.color(for: "#cc134f") == .enxameTint)
    }

    @Test func otherSavedColorsKeepTheirHex() {
        #expect(RetroColor.color(for: RetroColor.teal.hex) == Color(hex: RetroColor.teal.hex))
        #expect(RetroColor.color(for: "123456") == Color(hex: "123456"))
    }
}
