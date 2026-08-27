import WidgetKit
import SwiftUI

// MARK: - Streak Widget

struct StreakWidget: Widget {
    let kind: String = "StreakWidget"

    var body: some WidgetConfiguration {
        StaticConfiguration(kind: kind, provider: StreakProvider()) { entry in
            StreakWidgetView(entry: entry)
                .containerBackground(Color.widgetBackground, for: .widget)
        }
        .configurationDisplayName("Focus Streak")
        .description("Track your daily focus streak")
        .supportedFamilies([.systemSmall, .systemMedium, .accessoryCircular, .accessoryRectangular])
    }
}

// MARK: - Provider

struct StreakProvider: TimelineProvider {
    func placeholder(in context: Context) -> StreakEntry {
        StreakEntry(date: Date(), data: .placeholder)
    }

    func getSnapshot(in context: Context, completion: @escaping (StreakEntry) -> Void) {
        let entry = StreakEntry(date: Date(), data: WidgetData.load())
        completion(entry)
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<StreakEntry>) -> Void) {
        let entry = StreakEntry(date: Date(), data: WidgetData.load())
        let nextUpdate = Calendar.current.date(byAdding: .minute, value: 30, to: Date())!
        let timeline = Timeline(entries: [entry], policy: .after(nextUpdate))
        completion(timeline)
    }
}

struct StreakEntry: TimelineEntry {
    let date: Date
    let data: WidgetData
}

// MARK: - Views

struct StreakWidgetView: View {
    @Environment(\.widgetFamily) var family
    var entry: StreakEntry

    var body: some View {
        switch family {
        case .systemSmall:
            smallView
        case .systemMedium:
            mediumView
        case .accessoryCircular:
            circularView
        case .accessoryRectangular:
            rectangularView
        default:
            smallView
        }
    }

    // MARK: - Small Widget

    private var smallView: some View {
        VStack(spacing: 8) {
            HStack(spacing: 6) {
                Image(systemName: "flame")
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(Color.widgetTextSecondary)
                Text("Streak")
                    .font(.system(size: 12, weight: .medium))
                    .foregroundStyle(Color.widgetTextSecondary)
            }

            Text("\(entry.data.currentStreak)")
                .font(.system(size: 48, weight: .semibold, design: .rounded))
                .monospacedDigit()
                .foregroundStyle(Color.widgetTextPrimary)

            Text(entry.data.currentStreak == 1 ? "day" : "days")
                .font(.system(size: 12, weight: .medium))
                .foregroundStyle(Color.widgetTextTertiary)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    // MARK: - Medium Widget

    private var mediumView: some View {
        HStack(spacing: 0) {
            metricColumn(
                icon: "flame",
                value: "\(entry.data.currentStreak)",
                label: "day streak"
            )

            quietDivider

            metricColumn(
                icon: "clock",
                value: "\(entry.data.todayFocusMinutes)",
                label: "min today"
            )

            quietDivider

            metricColumn(
                icon: "timer",
                value: formattedTotalFocus,
                label: "total focus"
            )
        }
        .padding(.horizontal, 8)
    }

    private func metricColumn(icon: String, value: String, label: String) -> some View {
        VStack(spacing: 6) {
            Image(systemName: icon)
                .font(.system(size: 16, weight: .semibold))
                .foregroundStyle(Color.widgetTextSecondary)

            Text(value)
                .font(.system(size: 28, weight: .semibold, design: .rounded))
                .monospacedDigit()
                .foregroundStyle(Color.widgetTextPrimary)
                .minimumScaleFactor(0.7)
                .lineLimit(1)

            Text(label)
                .font(.system(size: 11, weight: .medium))
                .foregroundStyle(Color.widgetTextTertiary)
        }
        .frame(maxWidth: .infinity)
    }

    private var quietDivider: some View {
        Rectangle()
            .fill(Color.widgetBorder.opacity(0.7))
            .frame(width: 1, height: 56)
    }

    private var formattedTotalFocus: String {
        let minutes = entry.data.totalFocusMinutes
        if minutes >= 60 {
            let hours = minutes / 60
            return "\(hours)h"
        }
        return "\(minutes)m"
    }

    // MARK: - Lock Screen Widgets

    private var circularView: some View {
        ZStack {
            AccessoryWidgetBackground()
            VStack(spacing: 0) {
                Image(systemName: "flame")
                    .font(.caption.weight(.semibold))
                Text("\(entry.data.currentStreak)")
                    .font(.system(.title2, design: .rounded).weight(.semibold))
                    .monospacedDigit()
            }
        }
    }

    private var rectangularView: some View {
        HStack(spacing: 8) {
            Image(systemName: "flame")
                .font(.system(size: 14, weight: .semibold))
            VStack(alignment: .leading, spacing: 2) {
                Text("\(entry.data.currentStreak) day streak")
                    .font(.headline)
                Text("\(entry.data.todayFocusMinutes)m today")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }
    }
}

// MARK: - Preview

#Preview(as: .systemSmall) {
    StreakWidget()
} timeline: {
    StreakEntry(date: .now, data: .placeholder)
}

#Preview(as: .systemMedium) {
    StreakWidget()
} timeline: {
    StreakEntry(date: .now, data: .placeholder)
}
