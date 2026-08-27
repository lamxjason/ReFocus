import WidgetKit
import SwiftUI

// MARK: - Quick Start Widget

struct QuickStartWidget: Widget {
    let kind: String = "QuickStartWidget"

    var body: some WidgetConfiguration {
        StaticConfiguration(kind: kind, provider: QuickStartProvider()) { entry in
            QuickStartWidgetView(entry: entry)
                .containerBackground(Color.widgetBackground, for: .widget)
        }
        .configurationDisplayName("Quick Focus")
        .description("Start a focus session with one tap")
        .supportedFamilies([.systemSmall, .systemMedium])
    }
}

// MARK: - Provider

struct QuickStartProvider: TimelineProvider {
    func placeholder(in context: Context) -> QuickStartEntry {
        QuickStartEntry(date: Date(), data: .placeholder)
    }

    func getSnapshot(in context: Context, completion: @escaping (QuickStartEntry) -> Void) {
        let entry = QuickStartEntry(date: Date(), data: WidgetData.load())
        completion(entry)
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<QuickStartEntry>) -> Void) {
        let now = Date()
        let data = WidgetData.load()
        let dates = WidgetSessionTimelinePlanner.entryDates(
            now: now,
            isSessionActive: data.isSessionActive,
            sessionEndTime: data.sessionEndTime
        )
        var entries: [QuickStartEntry] = dates.map { date in
            let active = WidgetSessionTimelinePlanner.isActive(
                at: date,
                recordedActive: data.isSessionActive,
                sessionEndTime: data.sessionEndTime
            )
            return QuickStartEntry(
                date: date,
                data: WidgetData(
                    currentStreak: data.currentStreak,
                    totalFocusMinutes: data.totalFocusMinutes,
                    isSessionActive: active,
                    sessionEndTime: active ? data.sessionEndTime : nil,
                    todayFocusMinutes: data.todayFocusMinutes,
                    isSessionStrict: active && data.isSessionStrict
                )
            )
        }
        let nextUpdate = WidgetSessionTimelinePlanner.nextRefresh(
            now: now,
            isSessionActive: data.isSessionActive,
            sessionEndTime: data.sessionEndTime
        )
        completion(Timeline(entries: entries, policy: .after(nextUpdate)))
    }
}

struct QuickStartEntry: TimelineEntry {
    let date: Date
    let data: WidgetData
}

// MARK: - Views

struct QuickStartWidgetView: View {
    @Environment(\.widgetFamily) var family
    var entry: QuickStartEntry

    var body: some View {
        switch family {
        case .systemSmall:
            smallView
        case .systemMedium:
            mediumView
        default:
            smallView
        }
    }

    // MARK: - Small Widget

    private var smallView: some View {
        VStack(spacing: 8) {
            if entry.data.isSessionActive {
                Image(systemName: "timer")
                    .font(.system(size: 20, weight: .semibold))
                    .foregroundStyle(Color.widgetAccent)

                Text("Focusing")
                    .font(.system(size: 12, weight: .medium))
                    .foregroundStyle(Color.widgetTextSecondary)

                if let endTime = entry.data.sessionEndTime {
                    Text(endTime, style: .timer)
                        .font(.system(size: 24, weight: .semibold, design: .rounded))
                        .monospacedDigit()
                        .foregroundStyle(Color.widgetTextPrimary)
                        .minimumScaleFactor(0.75)
                }

                Link(destination: URL(string: entry.data.isSessionStrict ? "refocus://open?screen=focus" : "refocus://stop")!) {
                    Text(entry.data.isSessionStrict ? "Open ReFocus" : "Leave early")
                        .font(.system(size: 11, weight: .medium))
                        .foregroundStyle(Color.widgetLeaveEarly.opacity(0.78))
                }
            } else {
                Link(destination: URL(string: "refocus://start?duration=25")!) {
                    VStack(spacing: 8) {
                        ZStack {
                            Circle()
                                .fill(Color.widgetSurface)
                                .overlay(
                                    Circle()
                                        .stroke(Color.widgetBorder, lineWidth: 1)
                                )
                                .frame(width: 52, height: 52)

                            Image(systemName: "timer")
                                .font(.system(size: 22, weight: .semibold))
                                .foregroundStyle(Color.widgetAccent)
                        }

                        Text("Start focus")
                            .font(.system(size: 15, weight: .semibold))
                            .foregroundStyle(Color.widgetTextPrimary)

                        Text("25 min")
                            .font(.system(size: 12, weight: .medium))
                            .foregroundStyle(Color.widgetTextTertiary)
                    }
                }
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    // MARK: - Medium Widget

    private var mediumView: some View {
        HStack(spacing: 16) {
            if entry.data.isSessionActive {
                VStack(alignment: .leading, spacing: 6) {
                    HStack(spacing: 8) {
                        Image(systemName: "timer")
                            .font(.system(size: 16, weight: .semibold))
                            .foregroundStyle(Color.widgetAccent)

                        Text("Focusing")
                            .font(.system(size: 12, weight: .medium))
                            .foregroundStyle(Color.widgetTextSecondary)
                    }

                    if let endTime = entry.data.sessionEndTime {
                        Text(endTime, style: .timer)
                            .font(.system(size: 34, weight: .semibold, design: .rounded))
                            .monospacedDigit()
                            .foregroundStyle(Color.widgetTextPrimary)
                            .minimumScaleFactor(0.8)
                    }

                    Link(destination: URL(string: entry.data.isSessionStrict ? "refocus://open?screen=focus" : "refocus://stop")!) {
                        Text(entry.data.isSessionStrict ? "Open ReFocus" : "Leave early")
                            .font(.system(size: 12, weight: .medium))
                            .foregroundStyle(Color.widgetLeaveEarly.opacity(0.78))
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            } else {
                ForEach([15, 25, 45, 60], id: \.self) { duration in
                    Link(destination: URL(string: "refocus://start?duration=\(duration)")!) {
                        VStack(spacing: 6) {
                            ZStack {
                                Circle()
                                    .fill(Color.widgetSurface)
                                    .overlay(
                                        Circle()
                                            .stroke(Color.widgetBorder, lineWidth: 1)
                                    )
                                    .frame(width: 50, height: 50)

                                Image(systemName: "timer")
                                    .font(.system(size: 18, weight: .semibold))
                                    .foregroundStyle(Color.widgetAccent)
                            }

                            Text("\(duration)")
                                .font(.system(size: 15, weight: .semibold))
                                .foregroundStyle(Color.widgetTextPrimary)

                            Text("min")
                                .font(.system(size: 11, weight: .medium))
                                .foregroundStyle(Color.widgetTextTertiary)
                        }
                    }
                    .frame(maxWidth: .infinity)
                }
            }
        }
        .padding()
    }
}

// MARK: - Preview

#Preview(as: .systemSmall) {
    QuickStartWidget()
} timeline: {
    QuickStartEntry(date: .now, data: .placeholder)
}

#Preview(as: .systemMedium) {
    QuickStartWidget()
} timeline: {
    QuickStartEntry(date: .now, data: .placeholder)
}
