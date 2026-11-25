import CoreGraphics
import GafferDesignSystem
import SwiftUI

public enum CameraLayout: Equatable, Sendable {
    case portrait
    case column
    case landscape
    case split(Axis, first: CGFloat, second: CGFloat)

    public static func choose(
        size: CGSize, insets: EdgeInsets, division: CGRect?, isAccessibilitySize: Bool
    ) -> CameraLayout {
        if let division, !isAccessibilitySize {
            return division.width > division.height
                ? .split(.vertical, first: division.minY, second: division.maxY)
                : .split(.horizontal, first: division.minX, second: division.maxX)
        }
        let roomy = min(size.width, size.height) >= .readableColumn
        if size.width > size.height {
            guard roomy, size.width >= .inspectorMin * 2 else { return .landscape }
            return .split(.horizontal, first: size.width / 2, second: size.width / 2)
        }
        if roomy, !isAccessibilitySize {
            return .split(.vertical, first: size.height / 2, second: size.height / 2)
        }
        return insets.trailing > .spaceXL ? .column : .portrait
    }
}

struct CameraStage: View {
    @Environment(\.dynamicTypeSize) private var typeSize
    let onSettings: () -> Void

    var body: some View {
        GeometryReader { outer in
            let insets = outer.safeAreaInsets
            GeometryReader { proxy in
                let layout = CameraLayout.choose(
                    size: proxy.size, insets: insets, division: Self.division(in: proxy),
                    isAccessibilitySize: typeSize.isAccessibilitySize)
                ArrangedCamera(layout: layout, insets: insets, onSettings: onSettings)
                    .frame(width: proxy.size.width, height: proxy.size.height)
            }
            .ignoresSafeArea()
        }
    }

    static func division(in proxy: GeometryProxy) -> CGRect? {
        if #available(iOS 27.1, macOS 27.1, visionOS 27.1, *) {
            return proxy.reservedRegions(kind: .division).first(where: \.isActive)?.frame
        }
        return nil
    }
}

private struct ArrangedCamera: View {
    let layout: CameraLayout
    let insets: EdgeInsets
    let onSettings: () -> Void

    var body: some View {
        switch layout {
        case .portrait:
            PortraitCamera(insets: insets, onSettings: onSettings)
        case .column:
            HStack(spacing: .spaceM) {
                VStack(spacing: .spaceM) {
                    CameraBand(isNarrow: false)
                    ViewfinderPane()
                }
                .padding([.leading, .vertical], .spaceL)
                .padding(.top, insets.top)
                .padding(.bottom, insets.bottom)
                CameraColumn(axis: .vertical, showsMode: true, onSettings: onSettings)
                    .frame(width: max(insets.trailing, .badgeXL + .spaceL))
                    .padding(.top, CameraMetrics.columnTop)
                    .padding(.bottom, insets.bottom + .spaceL)
            }
            .padding(.leading, insets.leading)
        case .landscape:
            LandscapeCamera(insets: insets, onSettings: onSettings)
        case .split(let axis, let first, let second):
            SplitCamera(
                axis: axis, first: first, second: second, insets: insets, onSettings: onSettings)
        }
    }
}

private struct PortraitCamera: View {
    let insets: EdgeInsets
    let onSettings: () -> Void

    var body: some View {
        ZStack {
            Viewfinder(cornerRadius: 0)
                .aspectRatio(9 / 16, contentMode: .fit)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            VStack(spacing: 0) {
                CameraBand(isNarrow: false)
                    .padding(.spaceL)
                    .padding(.top, insets.top)
                    .background(Color.black.opacity(.opacitySoft))
                Spacer(minLength: 0)
                VStack(spacing: .spaceM) {
                    UnderRow()
                    CameraColumn(axis: .horizontal, showsMode: false, onSettings: onSettings)
                }
                .padding(.spaceL)
                .padding(.bottom, insets.bottom)
                .background(Color.black.opacity(.opacitySoft))
            }
        }
        .padding([.leading, .trailing], insets)
    }
}

private struct LandscapeCamera: View {
    let insets: EdgeInsets
    let onSettings: () -> Void

    var body: some View {
        HStack(spacing: 0) {
            Viewfinder(cornerRadius: 0)
                .aspectRatio(16 / 9, contentMode: .fit)
            VStack(alignment: .leading, spacing: .spaceM) {
                ScrollView {
                    CameraBand(isNarrow: true)
                }
                .scrollBounceBehavior(.basedOnSize)
                UnderRow()
                CameraColumn(axis: .horizontal, showsMode: false, onSettings: onSettings)
            }
            .padding(.spaceM)
            .padding(.top, insets.top)
            .padding(.bottom, insets.bottom)
            .padding(.trailing, insets.trailing)
            .frame(minWidth: CameraMetrics.narrowPanel)
        }
    }
}

private struct SplitCamera: View {
    let axis: Axis
    let first: CGFloat
    let second: CGFloat
    let insets: EdgeInsets
    let onSettings: () -> Void

    var body: some View {
        if axis == .horizontal {
            HStack(spacing: 0) {
                ViewfinderPane()
                    .padding(.spaceL)
                    .padding([.leading, .top, .bottom], insets)
                    .frame(width: first)
                Color.clear.frame(width: second - first)
                HStack(alignment: .top, spacing: .spaceM) {
                    InfoPane()
                    CameraColumn(axis: .vertical, showsMode: false, onSettings: onSettings)
                        .frame(width: .badgeXL + .spaceS)
                }
                .padding(.spaceL)
                .padding([.trailing, .top, .bottom], insets)
            }
        } else {
            VStack(spacing: 0) {
                ViewfinderPane()
                    .padding(.spaceL)
                    .padding([.leading, .trailing, .top], insets)
                    .frame(height: first)
                Color.clear.frame(height: second - first)
                VStack(spacing: .spaceM) {
                    InfoPane()
                    CameraColumn(axis: .horizontal, showsMode: true, onSettings: onSettings)
                }
                .padding(.spaceL)
                .padding([.leading, .trailing, .bottom], insets)
            }
        }
    }
}

private struct InfoPane: View {
    var body: some View {
        VStack(alignment: .leading, spacing: .spaceM) {
            CameraBand(isNarrow: false)
            PreflightList()
                .scrollContentBackground(.hidden)
        }
    }
}

extension View {
    fileprivate func padding(_ edges: Edge.Set, _ insets: EdgeInsets) -> some View {
        padding(
            EdgeInsets(
                top: edges.contains(.top) ? insets.top : 0,
                leading: edges.contains(.leading) ? insets.leading : 0,
                bottom: edges.contains(.bottom) ? insets.bottom : 0,
                trailing: edges.contains(.trailing) ? insets.trailing : 0))
    }
}
