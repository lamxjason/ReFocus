import Foundation

enum QALaunchRoutingContractError: Error, CustomStringConvertible {
    case missingFile(String)
    case missingContract(String)

    var description: String {
        switch self {
        case .missingFile(let path):
            return "Missing file: \(path)"
        case .missingContract(let message):
            return message
        }
    }
}

let root = URL(fileURLWithPath: FileManager.default.currentDirectoryPath)

func source(_ path: String) throws -> String {
    let url = root.appendingPathComponent(path)
    guard FileManager.default.fileExists(atPath: url.path) else {
        throw QALaunchRoutingContractError.missingFile(path)
    }

    return try String(contentsOf: url, encoding: .utf8)
}

func require(_ condition: @autoclosure () -> Bool, _ message: String) throws {
    guard condition() else {
        throw QALaunchRoutingContractError.missingContract(message)
    }
}

let content = try source("ReFocus/App/ContentView.swift")
let app = try source("ReFocus/App/ReFocusApp.swift")
let project = try source("ReFocus.xcodeproj/project.pbxproj")
let developmentStatus = try source("DEVELOPMENT_STATUS.md")

try require(
    content.contains("#if DEBUG\nstruct ReFocusQALaunchRoute") &&
        content.contains("environment[\"REFOCUS_QA_TAB\"]") &&
        content.contains("environment[\"REFOCUS_QA_SCREEN\"]") &&
        content.contains("environment[\"REFOCUS_QA_MODAL\"]") &&
        content.contains("argumentValue(for: \"--refocus-qa-tab\")") &&
        content.contains("argumentValue(for: \"--refocus-qa-screen\")") &&
        content.contains("argumentValue(for: \"--refocus-qa-modal\")") &&
        content.contains("let launchTab = environment[\"REFOCUS_QA_TAB\"] ?? argumentValue(for: \"--refocus-qa-tab\")") &&
        content.contains("if launchTab != nil || launchScreen != nil || launchModal != nil") &&
        content.contains("defaults.string(forKey: \"refocus.qa.tab\")") &&
        content.contains("defaults.string(forKey: \"refocus.qa.screen\")") &&
        content.contains("defaults.string(forKey: \"refocus.qa.modal\")"),
    "ContentView must keep QA launch routing debug-only and support env vars, launch arguments, and simulator-writable defaults without mixing fresh argv/env routes with stale stored defaults."
)

try require(
    content.contains("static func queueCurrentRouteForLaunch") &&
        content.contains("defaults.set(true, forKey: \"hasCompletedOnboarding\")") &&
        content.contains("defaults.set(true, forKey: \"macHasCompletedOnboarding\")") &&
        content.contains("defaults.removeObject(forKey: ReFocusDeepLinkKey.pendingTab)") &&
        content.contains("defaults.removeObject(forKey: ReFocusDeepLinkKey.pendingScreen)") &&
        content.contains("defaults.removeObject(forKey: ReFocusDeepLinkKey.pendingModal)") &&
        app.contains("init()") &&
        app.contains("ReFocusQALaunchRoute.queueCurrentRouteForLaunch") &&
        app.contains("selectIOSTab: Self.iOSTabIndex(tab:screen:modal:)") &&
        app.contains("selectMacSection: Self.macSection(tab:screen:modal:)"),
    "QA launch routes must be queued at app startup before SwiftUI onboarding or sheets can race the requested audit surface."
)

try require(
    project.contains("E06A39622F07AF64000A05DB /* Debug */") &&
        project.contains("SWIFT_ACTIVE_COMPILATION_CONDITIONS = \"$(inherited) DEBUG\";"),
    "The main ReFocus app target Debug configuration must compile DEBUG-only QA helpers."
)

try require(
    content.components(separatedBy: "private func applyQALaunchNavigationIfNeeded()").count >= 3,
    "Both iOSContentView and MacContentView must apply QA launch navigation."
)

try require(
        content.contains("guard !didApplyQALaunchNavigation, let route = ReFocusQALaunchRoute.current") &&
        content.contains("didApplyQALaunchNavigation = true") &&
        content.contains("hasCompletedOnboarding = true") &&
        content.components(separatedBy: "ReFocusQALaunchRoute.clearStoredRoute()").count >= 3 &&
        content.contains("defaults.removeObject(forKey: ReFocusDeepLinkKey.pendingTab)") &&
        content.contains("defaults.removeObject(forKey: ReFocusDeepLinkKey.pendingScreen)") &&
        content.contains("defaults.removeObject(forKey: ReFocusDeepLinkKey.pendingModal)"),
    "QA launch routing must apply once, clear stored QA defaults plus stale pending navigation, and prevent onboarding from covering routed audit surfaces."
)

try require(
    content.contains("if didApplyQALaunchNavigation || hasPendingNavigationRequest()") &&
        content.contains("private func hasPendingNavigationRequest() -> Bool"),
    "iOS QA launch routing must suppress automatic onboarding while a launch route or pending navigation request is being delivered."
)

try require(
    content.contains("if let tabIndex = tabIndex(for: route.screen ?? route.tab ?? route.modal)") &&
        content.contains("selectedTab = tabIndex") &&
        content.contains("preferInlineRootModal: true") &&
        content.contains("handleNavigationRequest(notification)") &&
        content.contains("if !isRootHandledModal(modal)") &&
        content.contains("NotificationCenter.default.post(notification)") &&
        content.contains("private func isRootHandledModal(_ modal: String?) -> Bool") &&
        content.contains("case \"paywall\", \"upgrade\""),
    "iOS QA launch routing must select the target tab, directly handle root-owned modals once, and only reuse the internal notification bus for nested surfaces."
)

try require(
    content.contains("if shouldReplayFocusNestedRequest(screen: route.screen, modal: route.modal)") &&
        content.components(separatedBy: "DispatchQueue.main.asyncAfter(deadline: .now() + 0.85)").count >= 3 &&
        content.components(separatedBy: "preferInlineRootModal: true").count >= 3,
    "Direct iOS QA launch routes must replay nested Focus sheet requests so screens like quick-block-editor do not race the FocusSessionView notification listener."
)

try require(
    content.contains("@Environment(\\.horizontalSizeClass) private var horizontalSizeClass") &&
        content.contains("@State private var qaInlineModal: String?") &&
        content.contains("@ViewBuilder\n    var body: some View") &&
        content.contains("if let qaInlineModal") &&
        content.contains("qaInlineModalHost(qaInlineModal)") &&
        content.contains("private var mainContent: some View") &&
        content.contains("if preferInlineRootModal, horizontalSizeClass == .regular, isRootHandledModal(modal)") &&
        content.contains("showingOnboarding = false") &&
        content.contains("showingPaywall = false") &&
        content.contains("showingSyncSignIn = false") &&
        content.contains("selectedTab = 0") &&
        content.contains("UserDefaults.standard.removeObject(forKey: \"refocus.qa.connectedDevicesPreview\")") &&
        content.contains("qaInlineModalHost(_ modal: String)") &&
        content.contains("PremiumPaywallView()") &&
        !content.contains(".overlay {\n            if let qaInlineModal") &&
        !content.contains("NSLog(\"ReFocus QA launch route"),
    "Regular-width iOS/iPad QA launch routes must replace root content with an inline modal host, clear stale diagnostics preview state, and avoid noisy route logging so paywall screenshots are not blocked by UIKit sheet presentation races."
)

try require(
    content.contains("private func navigationUserInfo(tab: String?, screen: String?, modal: String?) -> [AnyHashable: Any]") &&
        content.contains("if let tab { userInfo[ReFocusDeepLinkKey.tab] = tab }") &&
        content.contains("if let screen { userInfo[ReFocusDeepLinkKey.screen] = screen }") &&
        content.contains("if let modal { userInfo[ReFocusDeepLinkKey.modal] = modal }") &&
        app.contains("private static func navigationUserInfo(tab: String?, screen: String?, modal: String?) -> [AnyHashable: Any]"),
    "Navigation userInfo must omit nil optional values so modal routes are carried as plain strings."
)

try require(
    content.contains("if let section = section(for: route.screen ?? route.tab ?? route.modal)") &&
        content.contains("selectedSectionRaw = section.rawValue") &&
        content.contains("handleNavigationRequest(notification)") &&
        content.contains("NotificationCenter.default.post(notification)"),
    "macOS QA launch routing must select the target sidebar section and reuse the existing internal navigation bus."
)

try require(
    app.contains("case \"apps\", \"app-picker\", \"mac-app-picker\":\n            return \"Mac Apps\"") &&
        app.contains("case \"blocks\", \"protection\":\n            return \"Mac Apps\""),
    "macOS QA launch routing must use the real Mac Apps sidebar label so protection/app audits do not silently route to a missing section."
)

try require(
        app.contains("#elseif os(macOS)\nimport AppKit") &&
        app.contains("captureMacQASnapshotIfRequested()") &&
        app.contains("private static func captureMacQASnapshotIfRequested()") &&
        app.contains("DispatchQueue.main.asyncAfter(deadline: .now() + 1.15)") &&
        app.contains("REFOCUS_QA_SNAPSHOT") &&
        app.contains("--refocus-qa-snapshot") &&
        app.contains("hostingSnapshotPNGData(content: content, width: width, height: height)") &&
        app.contains("NSHostingView(rootView: content)") &&
        app.contains("bitmapImageRepForCachingDisplay") &&
        app.contains("ImageRenderer(content: content)") &&
        app.contains("renderer.nsImage") &&
        app.contains("NSBitmapImageRep"),
    "macOS QA must support a DEBUG renderer snapshot path so design audits are not blocked by host screen-capture/window-server quirks."
)

try require(
    !content.contains("REFOCUS_QA_SCREEN") || !content.contains("UIApplication.shared.open(URL(string: \"refocus://"),
    "QA launch routing must not open refocus:// URLs that trigger iOS custom-scheme confirmation prompts."
)

try require(
    developmentStatus.contains("QA Launch Routing") &&
        developmentStatus.contains("REFOCUS_QA_SCREEN") &&
        developmentStatus.contains("REFOCUS_QA_SNAPSHOT") &&
        developmentStatus.contains("VerifyQALaunchRoutingContract.swift"),
    "Development status must record the QA launch routing and macOS renderer snapshot harness."
)

print("QA launch routing verified: debug simulator/macOS audits can route screens and save macOS renderer snapshots without custom-scheme prompts.")
