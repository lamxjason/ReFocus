import SwiftUI

struct TotalActivityView: View {
    let totalActivity: ActivityReport

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("On this iPhone")
                .font(.system(size: 13, weight: .medium))
                .foregroundStyle(Color(white: 0.62))

            Text(formatDuration(totalActivity.totalDuration))
                .font(.system(size: 32, weight: .semibold, design: .rounded))
                .monospacedDigit()
                .foregroundStyle(Color(white: 0.95))

            if totalActivity.totalDuration == 0 {
                Text("Screen Time usage appears here after this iPhone authorizes it. This panel does not invent time.")
                    .font(.system(size: 13, weight: .regular))
                    .foregroundStyle(Color(white: 0.55))
                    .fixedSize(horizontal: false, vertical: true)
            } else {
                if !totalActivity.categoryBreakdown.isEmpty {
                    VStack(alignment: .leading, spacing: 8) {
                        ForEach(sortedCategories, id: \.name) { row in
                            HStack {
                                Text(row.name)
                                    .foregroundStyle(Color(white: 0.82))
                                Spacer()
                                Text(formatDuration(row.duration))
                                    .monospacedDigit()
                                    .foregroundStyle(Color(white: 0.62))
                            }
                            .font(.system(size: 14, weight: .medium))
                        }
                    }
                }

                if !totalActivity.topApps.isEmpty {
                    VStack(alignment: .leading, spacing: 8) {
                        Text("Most used")
                            .font(.system(size: 12, weight: .medium))
                            .foregroundStyle(Color(white: 0.55))
                        ForEach(totalActivity.topApps.prefix(5), id: \.name) { app in
                            HStack {
                                Text(app.name)
                                    .foregroundStyle(Color(white: 0.9))
                                Spacer()
                                Text(formatDuration(app.duration))
                                    .monospacedDigit()
                                    .foregroundStyle(Color(white: 0.62))
                            }
                            .font(.system(size: 14, weight: .medium))
                        }
                    }
                }
            }
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color(red: 11 / 255, green: 12 / 255, blue: 15 / 255))
    }

    private var sortedCategories: [(name: String, duration: TimeInterval)] {
        totalActivity.categoryBreakdown
            .map { (name: $0.key, duration: $0.value) }
            .sorted { $0.duration > $1.duration }
    }

    private func formatDuration(_ duration: TimeInterval) -> String {
        let hours = Int(duration) / 3600
        let minutes = (Int(duration) % 3600) / 60
        if hours > 0 {
            return "\(hours)h \(minutes)m"
        }
        return "\(minutes)m"
    }
}
