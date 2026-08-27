import SwiftUI

@main
struct ReFocusWatchApp: App {
    @StateObject private var model = WatchSessionModel()

    var body: some Scene {
        WindowGroup {
            WatchSessionView(model: model)
                .task {
                    #if DEBUG
                    if let state = visualQAState {
                        model.applyQAPreviewState(state)
                        return
                    }
                    if let command = transportQACommand {
                        try? await Task.sleep(for: .milliseconds(500))
                        await model.refresh()
                        switch command {
                        case "start":
                            await model.start(durationSeconds: 5 * 60)
                        case "extend":
                            await model.extend(seconds: 5 * 60)
                        case "stop":
                            await model.stopSoftSession()
                        default:
                            break
                        }
                        return
                    }
                    #endif
                    await model.refresh()
                }
        }
    }

    #if DEBUG
    private var visualQAState: String? {
        launchValue(after: "--refocus-watch-qa-state")
    }

    private var transportQACommand: String? {
        launchValue(after: "--refocus-watch-qa-command")
    }

    private func launchValue(after flag: String) -> String? {
        let arguments = ProcessInfo.processInfo.arguments
        guard let flagIndex = arguments.firstIndex(of: flag) else {
            return nil
        }
        let valueIndex = arguments.index(after: flagIndex)
        guard arguments.indices.contains(valueIndex) else {
            return nil
        }
        return arguments[valueIndex]
    }
    #endif
}
