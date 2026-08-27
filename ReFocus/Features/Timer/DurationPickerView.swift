import SwiftUI

struct DurationPickerView: View {
    @Binding var duration: TimeInterval
    @Environment(\.dismiss) var dismiss
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @StateObject private var modeManager = FocusModeManager.shared

    @State private var hours: Int = 0
    @State private var minutes: Int = 25

    private var modeColor: Color {
        guard let mode = modeManager.selectedMode else {
            return DesignSystem.Colors.accent
        }
        return mode.primaryColor
    }

    private var previewLabel: String {
        String(format: "%d:%02d", hours, minutes)
    }

    var body: some View {
        NavigationStack {
            ZStack {
                DesignSystem.Colors.background
                    .ignoresSafeArea()

                VStack(spacing: DesignSystem.Spacing.xl) {
                    VStack(spacing: DesignSystem.Spacing.sm) {
                        Image(systemName: ReFocusIconography.Tab.focus)
                            .font(.system(size: DesignSystem.Sizes.iconSize, weight: .medium))
                            .foregroundStyle(DesignSystem.Colors.textTertiary)
                            .symbolRenderingMode(.hierarchical)

                        durationPreview
                    }

                    // Platform-specific picker
                    #if os(iOS)
                    // iOS: Wheel pickers
                    HStack(spacing: DesignSystem.Spacing.lg) {
                        // Hours
                        VStack(spacing: DesignSystem.Spacing.xs) {
                            Text("Hours")
                                .font(DesignSystem.Typography.caption)
                                .foregroundStyle(DesignSystem.Colors.textTertiary)

                            Picker("Hours", selection: $hours) {
                                ForEach(0..<24, id: \.self) { hour in
                                    Text("\(hour)")
                                        .font(DesignSystem.Typography.subheadline)
                                        .tag(hour)
                                }
                            }
                            .pickerStyle(.wheel)
                            .frame(width: 80, height: 100)
                            .clipped()
                        }

                        Text(":")
                            .font(DesignSystem.Typography.headline)
                            .foregroundStyle(DesignSystem.Colors.textSecondary)
                            .padding(.top, DesignSystem.Spacing.lg)

                        // Minutes
                        VStack(spacing: DesignSystem.Spacing.xs) {
                            Text("Minutes")
                                .font(DesignSystem.Typography.caption)
                                .foregroundStyle(DesignSystem.Colors.textTertiary)

                            Picker("Minutes", selection: $minutes) {
                                ForEach(0..<60, id: \.self) { minute in
                                    Text(String(format: "%02d", minute))
                                        .font(DesignSystem.Typography.subheadline)
                                        .tag(minute)
                                }
                            }
                            .pickerStyle(.wheel)
                            .frame(width: 80, height: 100)
                            .clipped()
                        }
                    }
                    .padding(DesignSystem.Spacing.lg)
                    .focusGlassCard(cornerRadius: DesignSystem.Radius.xl, elevated: true)
                    #else
                    // macOS: Custom inline picker with chevrons
                    MacInlineDurationPicker(
                        label: "",
                        hours: $hours,
                        minutes: $minutes,
                        accentColor: modeColor
                    )
                    #endif

                    // Quick presets — Tiimo-style chips with timer icons
                    VStack(alignment: .leading, spacing: DesignSystem.Spacing.sm) {
                        Text("Presets")
                            .sectionHeader()
                            .padding(.horizontal, DesignSystem.Spacing.xs)

                        LazyVGrid(columns: [
                            GridItem(.flexible()),
                            GridItem(.flexible()),
                            GridItem(.flexible())
                        ], spacing: DesignSystem.Spacing.sm) {
                            PresetButton(label: "5m", totalMinutes: 5, hours: $hours, minutes: $minutes, accentColor: modeColor)
                            PresetButton(label: "15m", totalMinutes: 15, hours: $hours, minutes: $minutes, accentColor: modeColor)
                            PresetButton(label: "25m", totalMinutes: 25, hours: $hours, minutes: $minutes, accentColor: modeColor)
                            PresetButton(label: "45m", totalMinutes: 45, hours: $hours, minutes: $minutes, accentColor: modeColor)
                            PresetButton(label: "1h", totalMinutes: 60, hours: $hours, minutes: $minutes, accentColor: modeColor)
                            PresetButton(label: "2h", totalMinutes: 120, hours: $hours, minutes: $minutes, accentColor: modeColor)
                        }
                    }
                    .padding(DesignSystem.Spacing.md)
                    .focusGlassCard(cornerRadius: DesignSystem.Radius.lg)

                    // Confirm button
                    Button {
                        duration = TimeInterval(hours * 3600 + minutes * 60)
                        dismiss()
                    } label: {
                        Text("Set Duration")
                    }
                    .buttonStyle(ColoredPrimaryButtonStyle(color: modeColor))
                    .padding(.top, DesignSystem.Spacing.xs)
                }
                .padding(.horizontal, DesignSystem.Spacing.lg)
                .padding(.bottom, DesignSystem.Spacing.xxl)
            }
            .safeAreaInset(edge: .top) {
                HStack {
                    Text("Duration")
                        .font(DesignSystem.Typography.subheadline)
                        .fontWeight(.semibold)
                        .foregroundStyle(DesignSystem.Colors.textPrimary)
                    Spacer()
                    Button {
                        dismiss()
                    } label: {
                        Image(systemName: "xmark.circle.fill")
                            .font(.system(size: 28))
                            .symbolRenderingMode(.hierarchical)
                            .foregroundStyle(DesignSystem.Colors.textTertiary)
                    }
                    .buttonStyle(.plain)
                }
                .padding(.horizontal, DesignSystem.Spacing.lg)
                .padding(.top, DesignSystem.Spacing.lg)
                .padding(.bottom, DesignSystem.Spacing.md)
                .background(DesignSystem.Colors.background.opacity(0.92))
            }
            #if os(iOS)
            .navigationBarHidden(true)
            #endif
            .onAppear {
                let totalMinutes = Int(duration / 60)
                hours = totalMinutes / 60
                minutes = totalMinutes % 60
            }
        }
        .preferredColorScheme(.dark)
        .transaction { transaction in
            if reduceMotion {
                transaction.animation = nil
                transaction.disablesAnimations = true
            }
        }
        #if os(iOS)
        .presentationDetents([.medium])
        .presentationDragIndicator(.visible)
        .presentationBackground(DesignSystem.Colors.background)
        #endif
    }

    @ViewBuilder
    private var durationPreview: some View {
        let label = Text(previewLabel)
            .font(DesignSystem.Typography.timerSmall)
            .foregroundStyle(DesignSystem.Colors.textPrimary)
            .monospacedDigit()

        if reduceMotion {
            label
        } else {
            label
                .contentTransition(.numericText())
                .animation(ReFocusMotion.press, value: hours)
                .animation(ReFocusMotion.press, value: minutes)
        }
    }
}

struct PresetButton: View {
    let label: String
    let totalMinutes: Int
    @Binding var hours: Int
    @Binding var minutes: Int
    var accentColor: Color = DesignSystem.Colors.accent

    private var isSelected: Bool {
        hours * 60 + minutes == totalMinutes
    }

    var body: some View {
        Button {
            withAnimation(DesignSystem.Animation.quick) {
                hours = totalMinutes / 60
                minutes = totalMinutes % 60
            }
        } label: {
            HStack(spacing: DesignSystem.Spacing.xxs) {
                Image(systemName: ReFocusIconography.Tab.focus)
                    .font(.system(size: DesignSystem.Sizes.iconSizeSmall, weight: .semibold))
                    .symbolRenderingMode(.hierarchical)

                Text(label)
                    .font(DesignSystem.Typography.captionMedium)
            }
            .foregroundStyle(isSelected ? DesignSystem.Colors.background : DesignSystem.Colors.textSecondary)
            .frame(maxWidth: .infinity)
            .frame(minHeight: 44)
            .padding(.vertical, DesignSystem.Spacing.sm + 2)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .background {
            RoundedRectangle(cornerRadius: DesignSystem.Radius.md, style: .continuous)
                .fill(isSelected ? accentColor : DesignSystem.Colors.backgroundElevated)
        }
        .overlay {
            RoundedRectangle(cornerRadius: DesignSystem.Radius.md, style: .continuous)
                .strokeBorder(
                    isSelected ? accentColor.opacity(0.55) : DesignSystem.Colors.borderSubtle,
                    lineWidth: 1
                )
        }
        .shadow(
            color: isSelected ? accentColor.opacity(0.18) : Color.clear,
            radius: 8,
            y: 2
        )
        .accessibilityLabel("\(label) duration")
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }
}


#Preview {
    DurationPickerView(duration: .constant(25 * 60))
}
