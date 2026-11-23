import GafferDesignSystem
import GafferResource
import Lottie
import SwiftUI

public enum GafferAnimation: String, CaseIterable, Sendable {
    case backup
    case done
    case editor
    case launch
    case privacy
    case widgets
}

public struct GafferAnimationView: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.appTint) private var appTint
    @Environment(\.self) private var environment
    @State private var isLooping = false
    private let animation: GafferAnimation
    private let isStill: Bool

    public init(_ animation: GafferAnimation, isStill: Bool = false) {
        self.animation = animation
        self.isStill = isStill
    }

    public var body: some View {
        tinted(
            LottieView(animation: loaded)
                .playbackMode(playback)
                .animationDidFinish { completed in
                    if completed { isLooping = true }
                }
                .resizable()
        )
        .aspectRatio(16 / 9, contentMode: .fit)
        .accessibilityHidden(true)
    }

    private var playback: LottiePlaybackMode {
        if isPaused { return .paused(at: .marker("loop", position: .start)) }
        return isLooping
            ? .playing(.marker("loop", loopMode: .loop))
            : .playing(.marker("intro", loopMode: .playOnce))
    }

    private var isPaused: Bool {
        reduceMotion || isStill || MotionBudget.isConstrained
    }

    private var loaded: LottieAnimation? {
        AnimationStore.animation(animation)
    }

    private func tinted(_ view: LottieView<EmptyView>) -> LottieView<EmptyView> {
        var view = view
        for (name, color) in palette {
            view = view.valueProvider(
                ColorValueProvider(lottieColor(color)),
                for: AnimationKeypath(keypath: name + ".**.Color"))
        }
        return view
    }

    private var palette: [(String, Color)] {
        [
            ("tint", appTint), ("cyan", .enxameCyan), ("positive", .enxamePositive),
            ("warning", .enxameWarning), ("pro", .enxamePro), ("negative", .enxameNegative),
            ("ink", .primary), ("paper", .sheetBackground), ("neutral-2", .enxameNeutral2),
        ]
    }

    private func lottieColor(_ color: Color) -> LottieColor {
        let resolved = color.resolve(in: environment)
        return LottieColor(
            r: Double(resolved.red), g: Double(resolved.green), b: Double(resolved.blue),
            a: Double(resolved.opacity))
    }
}

@MainActor
private enum AnimationStore {
    private static var loaded: [GafferAnimation: LottieAnimation] = [:]

    static func animation(_ animation: GafferAnimation) -> LottieAnimation? {
        if let cached = loaded[animation] { return cached }
        guard let json = GafferResourceAnimation.json(named: animation.rawValue),
            let parsed = try? LottieAnimation.from(data: Data(json.utf8))
        else { return nil }
        loaded[animation] = parsed
        return parsed
    }
}
