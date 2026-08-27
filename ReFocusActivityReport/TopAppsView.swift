import SwiftUI

struct TopAppsView: View {
    let activityReport: ActivityReport

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Most used today")
                .font(.system(size: 13, weight: .medium))
                .foregroundStyle(Color(white: 0.62))

            if activityReport.topApps.isEmpty {
                Text("No Screen Time samples are available on this iPhone yet.")
                    .font(.system(size: 13, weight: .regular))
                    .foregroundStyle(Color(white: 0.55))
            } else {
                ForEach(activityReport.topApps.prefix(10), id: \.name) { app in
                    HStack {
                        Text(app.name)
                            .foregroundStyle(Color(white: 0.92))
                        Spacer()
                        Text(formatDuration(app.duration))
                            .monospacedDigit()
                            .foregroundStyle(Color(white: 0.62))
                    }
                    .font(.system(size: 14, weight: .medium))
                }
            }
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color(red: 11 / 255, green: 12 / 255, blue: 15 / 255))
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
