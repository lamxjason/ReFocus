import SwiftUI

struct FocusProtectionSummaryView: View {
    struct DisplayState: Equatable, Sendable {
        enum Tone: Equatable, Sendable {
            case neutral
            case active
            case needsAttention
        }

        let title: String
        let detail: String
        let status: String
        let accessibilityLabel: String
        let tone: Tone
    }

    enum Action: Equatable, Sendable {
        case open
    }

    let state: DisplayState
    let leadingMark: AnyView?
    let onAction: (Action) -> Void

    init(
        state: DisplayState,
        leadingMark: AnyView? = nil,
        onAction: @escaping (Action) -> Void
    ) {
        self.state = state
        self.leadingMark = leadingMark
        self.onAction = onAction
    }

    var body: some View {
        Button {
            onAction(.open)
        } label: {
            HStack(spacing: DesignSystem.Spacing.md) {
                if let leadingMark {
                    leadingMark
                        .frame(width: 72, height: 28, alignment: .leading)
                        .clipped()
                        .accessibilityHidden(true)
                }

                VStack(alignment: .leading, spacing: DesignSystem.Spacing.xs) {
                    if !state.title.isEmpty {
                        HStack(spacing: DesignSystem.Spacing.xs) {
                            Text(state.title)
                                .font(DesignSystem.Typography.bodyMedium)
                                .foregroundStyle(DesignSystem.Colors.textPrimary)

                            Spacer(minLength: DesignSystem.Spacing.xs)

                            if !state.status.isEmpty {
                                Text(state.status)
                                    .font(DesignSystem.Typography.captionMedium)
                                    .foregroundStyle(tint)
                                    .lineLimit(1)
                                    .minimumScaleFactor(0.78)
                                    .fixedSize(horizontal: true, vertical: false)
                            }
                        }
                    }

                    if !state.detail.isEmpty {
                        Text(state.detail)
                            .font(DesignSystem.Typography.bodyMedium)
                            .foregroundStyle(DesignSystem.Colors.textSecondary)
                            .lineLimit(2)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                }
                .layoutPriority(1)
            }
            .padding(.horizontal, DesignSystem.Spacing.xs)
            .padding(.vertical, DesignSystem.Spacing.sm)
            .frame(maxWidth: .infinity, alignment: .leading)
            .frame(minHeight: 44)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(state.accessibilityLabel)
        .accessibilityHint("Opens protection setup")
    }

    init(_ row: FocusBlockersRowPlanner.Row, leadingMark: AnyView? = nil, onAction: @escaping (Action) -> Void) {
        self.init(
            state: DisplayState(row),
            leadingMark: leadingMark,
            onAction: onAction
        )
    }
}

extension FocusProtectionSummaryView.DisplayState {
    init(_ row: FocusBlockersRowPlanner.Row) {
        let tone: Tone
        switch row.tone {
        case .neutral:
            tone = .neutral
        case .active:
            tone = .active
        case .needsAttention:
            tone = .needsAttention
        }

        self.init(
            title: row.title,
            detail: row.detail,
            status: row.status,
            accessibilityLabel: row.accessibilityLabel,
            tone: tone
        )
    }
}

private extension FocusProtectionSummaryView {
    var tint: Color {
        switch state.tone {
        case .neutral:
            return DesignSystem.Colors.textSecondary
        case .active:
            return DesignSystem.Colors.success
        case .needsAttention:
            return DesignSystem.Colors.warning
        }
    }
}
