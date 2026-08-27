import SwiftUI
import WatchKit

private enum WatchMotion {
    static let smallState = Animation.easeInOut(duration: 0.20)
}

struct WatchSessionView: View {
    @ObservedObject var model: WatchSessionModel
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.scenePhase) private var scenePhase

    var body: some View {
        Group {
            switch model.state {
            case .signedOut:
                WatchSignInView(model: model)
            case .idle:
                idleView
            case .pending(let command):
                pendingView(command)
            case .active(let session):
                activeView(session)
            case .disconnected(let cached):
                disconnectedView(cached)
            case .completed:
                completedView
            }
        }
        .containerBackground(.black.gradient, for: .navigation)
        .tint(.cyan)
        .animation(reduceMotion ? nil : WatchMotion.smallState, value: model.state)
        .onChange(of: model.state) { oldState, newState in
            playConfirmedHaptic(from: oldState, to: newState)
        }
        .onChange(of: scenePhase) { _, phase in
            if phase == .active {
                Task { await model.refresh() }
            }
        }
        .onOpenURL { _ in
            Task { await model.refresh() }
        }
    }

    private var idleView: some View {
        VStack(spacing: 10) {
            Image(systemName: "moon.stars.fill")
                .font(.system(size: 21, weight: .semibold))
                .foregroundStyle(.cyan)
                .accessibilityHidden(true)

            Text("\(Int(model.selectedDurationMinutes)) min")
                .font(.system(.title2, design: .rounded, weight: .semibold))
                .monospacedDigit()
                .focusable(true)
                .digitalCrownRotation(
                    $model.selectedDurationMinutes,
                    from: 5,
                    through: 120,
                    by: 5,
                    sensitivity: .medium,
                    isContinuous: false,
                    isHapticFeedbackEnabled: true
                )
                .accessibilityLabel("Focus duration")
                .accessibilityValue("\(Int(model.selectedDurationMinutes)) minutes")

            Text("Turn the Digital Crown")
                .font(.caption2)
                .foregroundStyle(.secondary)

            Button {
                Task {
                    await model.start(
                        durationSeconds: Int(model.selectedDurationMinutes) * 60
                    )
                }
            } label: {
                Label("Start focus", systemImage: "play.fill")
                    .frame(maxWidth: .infinity)
            }
            .buttonStyle(.borderedProminent)
            .accessibilityLabel("Start \(Int(model.selectedDurationMinutes)) minute focus")

            if let errorMessage = model.errorMessage {
                Text(errorMessage)
                    .font(.caption2)
                    .foregroundStyle(.orange)
                    .multilineTextAlignment(.center)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
    }

    private func activeView(_ session: WatchSessionSnapshot) -> some View {
        ScrollView {
            VStack(spacing: 9) {
                Text(session.isStrict ? "Session locked" : (session.modeName ?? "Focus"))
                    .font(.caption)
                    .foregroundStyle(session.isStrict ? .orange : .secondary)

                TimelineView(.periodic(from: .now, by: 1)) { context in
                    if let endTime = session.endTime, endTime > context.date {
                        Text(timerInterval: context.date...endTime, countsDown: true)
                            .font(.system(.title2, design: .rounded, weight: .semibold))
                            .monospacedDigit()
                            .minimumScaleFactor(0.7)
                            .accessibilityLabel("Remaining focus time")
                    } else {
                        Text("Finishing…")
                            .font(.headline)
                            .foregroundStyle(.secondary)
                    }
                }

                Button {
                    Task { await model.extend(seconds: 5 * 60) }
                } label: {
                    Label("Extend", systemImage: "plus.circle")
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.bordered)
                .controlSize(.small)
                .accessibilityLabel("Extend focus by five minutes")

                if session.isStrict {
                    Button {
                        Task { await model.continueStrictExitOnIPhone() }
                    } label: {
                        Label("Open iPhone", systemImage: "iphone")
                            .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.bordered)
                    .controlSize(.small)
                    .accessibilityLabel("Continue on iPhone to leave locked session")
                } else {
                    Button(role: .destructive) {
                        Task { await model.stopSoftSession() }
                    } label: {
                        Text("End focus")
                            .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.bordered)
                    .controlSize(.small)
                    .accessibilityLabel("End focus early")
                }

                if let errorMessage = model.errorMessage {
                    Text(errorMessage)
                        .font(.caption2)
                        .foregroundStyle(.orange)
                        .multilineTextAlignment(.center)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
        }
        .refreshable {
            await model.refresh()
        }
        .task(id: session.endTime) {
            await refreshAtSessionEnd(session.endTime)
        }
    }

    private func refreshAtSessionEnd(_ endTime: Date?) async {
        guard let endTime else { return }
        let remaining = endTime.timeIntervalSinceNow
        if remaining > 0 {
            try? await Task.sleep(for: .seconds(remaining))
        }
        guard !Task.isCancelled else { return }
        await model.refresh()
    }

    private func pendingView(_ command: WatchPendingCommand) -> some View {
        VStack(spacing: 10) {
            ProgressView()
            Text(pendingTitle(command))
                .font(.headline)
            Text("Waiting for confirmed session state")
                .font(.caption2)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
        }
        .accessibilityElement(children: .combine)
        .accessibilityLabel("\(pendingTitle(command)). Waiting for confirmation.")
    }

    private func disconnectedView(_ cached: WatchSessionSnapshot?) -> some View {
        VStack(spacing: 9) {
            Image(systemName: "wifi.slash")
                .font(.title2)
                .foregroundStyle(.orange)
            Text("Connection paused")
                .font(.headline)
            if let errorMessage = model.errorMessage {
                Text(errorMessage)
                    .font(.caption2)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
                    .fixedSize(horizontal: false, vertical: true)
            } else if cached?.isActive == true {
                Text("Last confirmed: focus active.")
                    .font(.caption2)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
                    .fixedSize(horizontal: false, vertical: true)
            }
            Button("Refresh") {
                Task { await model.refresh() }
            }
            .buttonStyle(.borderedProminent)
            .accessibilityLabel("Refresh focus session")
        }
    }

    private var completedView: some View {
        VStack(spacing: 10) {
            Image(systemName: "checkmark.circle.fill")
                .font(.largeTitle)
                .foregroundStyle(.cyan)
            Text("Focus complete")
                .font(.headline)
            Button("Done") {
                model.dismissCompletion()
            }
            .buttonStyle(.bordered)
        }
        .accessibilityElement(children: .combine)
        .accessibilityLabel("Focus complete")
    }

    private func pendingTitle(_ command: WatchPendingCommand) -> String {
        switch command {
        case .start: return "Starting"
        case .extend: return "Extending"
        case .stop: return "Ending"
        case .refresh: return "Refreshing"
        }
    }

    private func playConfirmedHaptic(
        from oldState: WatchSessionState,
        to newState: WatchSessionState
    ) {
        switch (oldState, newState) {
        case (.pending(.start), .active):
            WKInterfaceDevice.current().play(.start)
        case (_, .completed):
            WKInterfaceDevice.current().play(.success)
        case (_, .disconnected):
            WKInterfaceDevice.current().play(.failure)
        case (_, .active(let session)) where session.isStrict:
            WKInterfaceDevice.current().play(.notification)
        default:
            break
        }
    }
}
