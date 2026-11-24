import GafferDesignSystem
import SwiftUI

public struct EmptyStateView<Example: View>: View {
    private let title: LocalizedStringKey
    private let description: LocalizedStringKey
    private let actionTitle: LocalizedStringKey?
    private let action: (() -> Void)?
    private let secondaryTitle: LocalizedStringKey?
    private let secondaryAction: (() -> Void)?
    private let example: Example

    public init(
        title: LocalizedStringKey, description: LocalizedStringKey,
        actionTitle: LocalizedStringKey? = nil, action: (() -> Void)? = nil,
        secondaryTitle: LocalizedStringKey? = nil, secondaryAction: (() -> Void)? = nil,
        @ViewBuilder example: () -> Example
    ) {
        self.title = title
        self.description = description
        self.actionTitle = actionTitle
        self.action = action
        self.secondaryTitle = secondaryTitle
        self.secondaryAction = secondaryAction
        self.example = example()
    }

    public var body: some View {
        ContentUnavailableView {
            VStack(spacing: .spaceInset) {
                GuideExample(background: Color.secondary.opacity(.opacityFill)) { example }
                    .accessibilityHidden(true)
                Text(title).font(.titleMedium)
            }
        } description: {
            Text(description)
        } actions: {
            if let actionTitle, let action {
                Button(actionTitle, action: action).primaryButton()
            }
            if let secondaryTitle, let secondaryAction {
                Button(secondaryTitle, action: secondaryAction)
                    .font(.buttonLabel)
                    .buttonStyle(.borderless)
            }
        }
    }
}
