import SwiftUI
import WidgetKit

private struct ReFocusWatchEntry: TimelineEntry {
    let date: Date
    let isActive: Bool
    let endTime: Date?
    let isStrict: Bool
    let isStale: Bool
    let updatedAt: Date?
}

private struct ReFocusWatchProvider: TimelineProvider {
    private static let staleInterval: TimeInterval = 15 * 60

    func placeholder(in context: Context) -> ReFocusWatchEntry {
        let now = Date()
        return ReFocusWatchEntry(
            date: now,
            isActive: true,
            endTime: now.addingTimeInterval(25 * 60),
            isStrict: false,
            isStale: false,
            updatedAt: now
        )
    }

    func getSnapshot(in context: Context, completion: @escaping (ReFocusWatchEntry) -> Void) {
        completion(entry(at: Date()))
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<ReFocusWatchEntry>) -> Void) {
        let now = Date()
        let current = entry(at: now)
        var changeDates: [Date] = []
        var boundaryEntries: [ReFocusWatchEntry] = []

        if let updatedAt = current.updatedAt {
            let staleAt = updatedAt.addingTimeInterval(Self.staleInterval)
            if staleAt > now {
                changeDates.append(staleAt)
                boundaryEntries.append(entry(at: staleAt))
            }
        }
        if let endTime = current.endTime, endTime > now {
            if !changeDates.contains(endTime) {
                changeDates.append(endTime)
                boundaryEntries.append(entry(at: endTime))
            }
        }

        boundaryEntries.sort { $0.date < $1.date }
        let refresh = changeDates.min() ?? now.addingTimeInterval(Self.staleInterval)
        completion(Timeline(entries: [current] + boundaryEntries, policy: .after(refresh)))
    }

    private func entry(at date: Date) -> ReFocusWatchEntry {
        let defaults = UserDefaults(suiteName: "group.com.refocus.shared")
        let updatedAt = defaults?.object(forKey: "watch.complication.updatedAt") as? Date
        return ReFocusWatchEntry(
            date: date,
            isActive: defaults?.bool(forKey: "watch.complication.isActive") == true,
            endTime: defaults?.object(forKey: "watch.complication.endTime") as? Date,
            isStrict: defaults?.bool(forKey: "watch.complication.isStrict") == true,
            isStale: updatedAt.map { date.timeIntervalSince($0) >= Self.staleInterval } ?? true,
            updatedAt: updatedAt
        )
    }
}

private struct ReFocusWatchWidgetView: View {
    @Environment(\.widgetFamily) private var family
    let entry: ReFocusWatchEntry

    var body: some View {
        Group {
            switch family {
            case .accessoryCircular:
                circular
            case .accessoryRectangular:
                rectangular
            case .accessoryInline:
                inline
            default:
                rectangular
            }
        }
        .containerBackground(.black, for: .widget)
        .widgetURL(URL(string: "refocus-watch://focus"))
    }

    private var isCurrentActive: Bool {
        guard !entry.isStale,
              entry.isActive,
              let endTime = entry.endTime else {
            return false
        }
        return endTime > Date()
    }

    private var iconName: String {
        if entry.isStale { return "arrow.clockwise" }
        if isCurrentActive && entry.isStrict { return "lock.fill" }
        return "moon.stars.fill"
    }

    private var circular: some View {
        VStack(spacing: 1) {
            Image(systemName: iconName)
                .font(.caption2)
            timer
                .font(.caption2)
                .monospacedDigit()
        }
        .widgetLabel {
            Text(entry.isStale ? "Open ReFocus" : (isCurrentActive ? "Focus" : "Ready"))
        }
    }

    private var rectangular: some View {
        HStack(spacing: 6) {
            Image(systemName: iconName)
                .foregroundStyle(entry.isStale ? Color.secondary : Color.cyan)
            VStack(alignment: .leading, spacing: 1) {
                Text(
                    entry.isStale
                        ? "Update needed"
                        : (isCurrentActive ? (entry.isStrict ? "Locked focus" : "Focus") : "Ready")
                )
                    .font(.headline)
                timer
                    .font(.caption)
                    .monospacedDigit()
                    .foregroundStyle(.secondary)
            }
        }
    }

    private var inline: some View {
        Label {
            if entry.isStale {
                Text("Open ReFocus")
            } else {
                timer
            }
        } icon: {
            Image(systemName: iconName)
        }
    }

    @ViewBuilder
    private var timer: some View {
        let now = Date()
        if entry.isStale {
            Text("Open ReFocus")
        } else if entry.isActive, let endTime = entry.endTime, endTime > now {
            Text(timerInterval: now...endTime, countsDown: true)
        } else {
            Text("Start focus")
        }
    }
}

@main
struct ReFocusWatchWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "ReFocusWatchWidget", provider: ReFocusWatchProvider()) { entry in
            ReFocusWatchWidgetView(entry: entry)
        }
        .configurationDisplayName("ReFocus")
        .description("See your current focus at a glance.")
        .supportedFamilies([
            .accessoryCircular,
            .accessoryRectangular,
            .accessoryInline,
        ])
    }
}
