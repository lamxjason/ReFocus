import WidgetKit
import SwiftUI

// MARK: - Focus Status Widget

struct FocusStatusWidget: Widget {
    let kind: String = "FocusStatusWidget"

    var body: some WidgetConfiguration {
        StaticConfiguration(kind: kind, provider: FocusStatusProvider()) { entry in
            FocusStatusWidgetView(entry: entry)
                .containerBackground(Color.widgetBackground, for: .widget)
        }
        .configurationDisplayName("Focus Status")
        .description("See your current focus session status")
        .supportedFamilies([.systemSmall, .systemMedium])
    }
}

// MARK: - Provider

struct FocusStatusProvider: TimelineProvider {
    func placeholder(in context: Context) -> FocusStatusEntry {
        FocusStatusEntry(date: Date(), data: .placeholder, isActive: true)
    }

    func getSnapshot(in context: Context, completion: @escaping (FocusStatusEntry) -> Void) {
        let data = WidgetData.load()
        let entry = FocusStatusEntry(date: Date(), data: data, isActive: data.isSessionActive)
        completion(entry)
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<FocusStatusEntry>) -> Void) {
        let data = WidgetData.load()
        var entries: [FocusStatusEntry] = []

        let now = Date()
        let dates = WidgetSessionTimelinePlanner.entryDates(
            now: now,
            isSessionActive: data.isSessionActive,
            sessionEndTime: data.sessionEndTime
        )
        for date in dates {
            let active = WidgetSessionTimelinePlanner.isActive(
                at: date,
                recordedActive: data.isSessionActive,
                sessionEndTime: data.sessionEndTime
            )
            entries.append(
                FocusStatusEntry(
                    date: date,
                    data: WidgetData(
                        currentStreak: data.currentStreak,
                        totalFocusMinutes: data.totalFocusMinutes,
                        isSessionActive: active,
                        sessionEndTime: active ? data.sessionEndTime : nil,
                        todayFocusMinutes: data.todayFocusMinutes,
                        isSessionStrict: active && data.isSessionStrict
                    ),
                    isActive: active
                )
            )
        }

        let nextUpdate = WidgetSessionTimelinePlanner.nextRefresh(
            now: now,
            isSessionActive: data.isSessionActive,
            sessionEndTime: data.sessionEndTime
        )
        let timeline = Timeline(entries: entries, policy: .after(nextUpdate))
        completion(timeline)
    }
}

struct FocusStatusEntry: TimelineEntry {
    let date: Date
    let data: WidgetData
    let isActive: Bool
}

// MARK: - Views

struct FocusStatusWidgetView: View {
    @Environment(\.widgetFamily) var family
    var entry: FocusStatusEntry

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
            if entry.isActive {
                Image(systemName: "timer")
                    .font(.system(size: 20, weight: .semibold))
                    .foregroundStyle(Color.widgetAccent)

                Text("Focusing")
                    .font(.system(size: 12, weight: .medium))
                    .foregroundStyle(Color.widgetTextSecondary)

                if let endTime = entry.data.sessionEndTime {
                    Text(endTime, style: .timer)
                        .font(.system(size: 26, weight: .semibold, design: .rounded))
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
                                .frame(width: 44, height: 44)

                            Image(systemName: "timer")
                                .font(.system(size: 18, weight: .semibold))
                                .foregroundStyle(Color.widgetAccent)
                        }

                        Text("Ready to focus")
                            .font(.system(size: 14, weight: .semibold))
                            .foregroundStyle(Color.widgetTextPrimary)

                        Text("\(entry.data.todayFocusMinutes)m today")
                            .font(.system(size: 11, weight: .medium))
                            .foregroundStyle(Color.widgetTextTertiary)
                    }
                }
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    // MARK: - Medium Widget

    private var mediumView: some View {
        HStack(spacing: 20) {
            VStack(alignment: .leading, spacing: 6) {
                if entry.isActive {
                    Text("Focusing")
                        .font(.system(size: 12, weight: .medium))
                        .foregroundStyle(Color.widgetTextSecondary)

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
                } else {
                    Link(destination: URL(string: "refocus://start?duration=25")!) {
                        VStack(alignment: .leading, spacing: 6) {
                            ZStack {
                                Circle()
                                    .fill(Color.widgetSurface)
                                    .overlay(
                                        Circle()
                                            .stroke(Color.widgetBorder, lineWidth: 1)
                                    )
                                    .frame(width: 44, height: 44)

                                Image(systemName: "timer")
                                    .font(.system(size: 18, weight: .semibold))
                                    .foregroundStyle(Color.widgetAccent)
                            }

                            Text("Ready to focus")
                                .font(.system(size: 16, weight: .semibold))
                                .foregroundStyle(Color.widgetTextPrimary)

                            Text("Tap to start")
                                .font(.system(size: 12, weight: .medium))
                                .foregroundStyle(Color.widgetTextTertiary)
                        }
                    }
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)

            VStack(alignment: .leading, spacing: 10) {
                HStack(spacing: 6) {
                    Image(systemName: "flame")
                        .font(.system(size: 13, weight: .medium))
                        .foregroundStyle(Color.widgetTextSecondary)
                    Text("\(entry.data.currentStreak) day streak")
                        .foregroundStyle(Color.widgetTextSecondary)
                }

                HStack(spacing: 6) {
                    Image(systemName: "clock")
                        .font(.system(size: 13, weight: .medium))
                        .foregroundStyle(Color.widgetTextSecondary)
                    Text("\(entry.data.todayFocusMinutes)m today")
                        .foregroundStyle(Color.widgetTextSecondary)
                }
            }
            .font(.system(size: 13, weight: .medium))
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .padding(.horizontal, 4)
    }
}

// MARK: - Preview

#Preview(as: .systemSmall) {
    FocusStatusWidget()
} timeline: {
    FocusStatusEntry(date: .now, data: .placeholder, isActive: false)
    FocusStatusEntry(date: .now, data: WidgetData(
        currentStreak: 7,
        totalFocusMinutes: 1200,
        isSessionActive: true,
        sessionEndTime: Date().addingTimeInterval(1500),
        todayFocusMinutes: 45,
        isSessionStrict: false
    ), isActive: true)
}
