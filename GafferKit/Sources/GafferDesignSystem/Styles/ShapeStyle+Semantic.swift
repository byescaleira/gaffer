import SwiftUI

extension ShapeStyle where Self == Color {
    public static var positive: Color { .enxamePositive }
    public static var negative: Color { .enxameNegative }
    public static var warning: Color { .enxameWarning }
    public static var info: Color { .enxameCyan }
    public static var pro: Color { .enxamePro }
    public static var companion: Color { .enxameCyan }
    public static var disabled: Color { .gray }
    public static var subtleFill: Color { Color.secondary.opacity(.opacityFill) }
    public static var rowFill: Color { Color.secondary.opacity(0.08) }
}
