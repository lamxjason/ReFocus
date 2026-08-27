#if os(iOS)
import FamilyControls
import ManagedSettings
import SwiftUI
import UIKit

/// Reads the title Apple already shows for a Screen Time token.
///
/// `ApplicationToken` is opaque. The public `Label(token)` is the only
/// honest name source. If layout yields nothing, callers must treat that
/// as unread — not as an empty selection.
enum ScreenTimeTokenDisplayNameReader {
    @MainActor
    static func labels(in selection: FamilyActivitySelection) -> [String] {
        var names: [String] = []
        for token in selection.applicationTokens {
            if let name = read(Label(token).labelStyle(.titleOnly)) {
                names.append(name)
            }
        }
        for token in selection.webDomainTokens {
            if let name = read(Label(token).labelStyle(.titleOnly)) {
                names.append(name)
            }
        }
        return names
    }

    @MainActor
    static func firstText(in view: UIView) -> String? {
        if let label = view as? UILabel {
            if let text = sanitize(label.text) {
                return text
            }
        }
        if let text = sanitize(view.accessibilityLabel) {
            return text
        }
        for subview in view.subviews {
            if let text = firstText(in: subview) {
                return text
            }
        }
        return nil
    }

    @MainActor
    private static func read<Content: View>(_ view: Content) -> String? {
        let host = UIHostingController(rootView: view.fixedSize())
        host.view.backgroundColor = .clear
        let target = CGSize(width: 480, height: 64)
        host.view.bounds = CGRect(origin: .zero, size: target)
        host.view.setNeedsLayout()
        host.view.layoutIfNeeded()
        let fitting = host.sizeThatFits(in: target)
        host.view.bounds = CGRect(
            origin: .zero,
            size: CGSize(width: max(fitting.width, 8), height: max(fitting.height, 8))
        )
        host.view.layoutIfNeeded()
        return firstText(in: host.view)
    }

    private static func sanitize(_ raw: String?) -> String? {
        guard let raw else { return nil }
        let trimmed = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        return trimmed.isEmpty ? nil : trimmed
    }
}

/// Hosts token labels in the real window so Apple can resolve titles.
struct ScreenTimeTokenLabelProbe: UIViewControllerRepresentable {
    var selection: FamilyActivitySelection
    var onRead: (_ labels: [String], _ expectedTokenCount: Int, _ selectionIsEmpty: Bool) -> Void

    func makeUIViewController(context: Context) -> Host {
        Host()
    }

    func updateUIViewController(_ host: Host, context: Context) {
        host.read(selection, report: onRead)
    }

    final class Host: UIViewController {
        private var lastSignature = ""
        private var hosted: [UIViewController] = []

        func read(
            _ selection: FamilyActivitySelection,
            report: @escaping ([String], Int, Bool) -> Void
        ) {
            children.forEach { child in
                child.willMove(toParent: nil)
                child.view.removeFromSuperview()
                child.removeFromParent()
            }
            hosted.removeAll()

            func attach<Content: View>(_ view: Content) {
                let child = UIHostingController(rootView: view.fixedSize())
                addChild(child)
                child.view.backgroundColor = .clear
                child.view.frame = CGRect(x: 0, y: 0, width: 320, height: 44)
                child.view.alpha = 0.01
                self.view.addSubview(child.view)
                child.didMove(toParent: self)
                child.view.setNeedsLayout()
                child.view.layoutIfNeeded()
                hosted.append(child)
            }

            for token in selection.applicationTokens {
                attach(Label(token).labelStyle(.titleOnly))
            }
            for token in selection.webDomainTokens {
                attach(Label(token).labelStyle(.titleOnly))
            }

            publish(selection, report: report)
            DispatchQueue.main.async { [weak self] in
                self?.publish(selection, report: report)
            }
        }

        private func publish(
            _ selection: FamilyActivitySelection,
            report: ([String], Int, Bool) -> Void
        ) {
            let labels = hosted.compactMap { ScreenTimeTokenDisplayNameReader.firstText(in: $0.view) }
            let expected = selection.applicationTokens.count + selection.webDomainTokens.count
            let empty = selection.applicationTokens.isEmpty
                && selection.categoryTokens.isEmpty
                && selection.webDomainTokens.isEmpty
            let signature = "\(expected)|\(empty)|\(labels.joined(separator: "\u{1e}"))"
            guard signature != lastSignature else { return }
            lastSignature = signature
            report(labels, expected, empty)
        }
    }
}

enum ScreenTimeTokenSelectionSignature {
    static func encode(_ selection: FamilyActivitySelection) -> String {
        let encoded = (try? JSONEncoder().encode(selection))?.base64EncodedString() ?? ""
        return TokenIdentityProbePersistPlanner.selectionSignature(
            applicationCount: selection.applicationTokens.count,
            categoryCount: selection.categoryTokens.count,
            webDomainCount: selection.webDomainTokens.count,
            encodedSelection: encoded
        )
    }

    static func expectedReadableTokenCount(_ selection: FamilyActivitySelection) -> Int {
        selection.applicationTokens.count + selection.webDomainTokens.count
    }

    static func isEmpty(_ selection: FamilyActivitySelection) -> Bool {
        selection.applicationTokens.isEmpty
            && selection.categoryTokens.isEmpty
            && selection.webDomainTokens.isEmpty
    }
}

/// One picker gate for Apps, first-run, and Save-gated editors.
/// Live Label reads may stage titles. Global hosts persist only after a
/// committed pick. Cancel reverts titles and drops unsaved probe hosts.
struct ScreenTimeTokenIdentityCommitGate: ViewModifier {
    enum Mode {
        case persistGlobalHosts
        case stageTitlesOnly
    }

    let selection: FamilyActivitySelection
    let pickerIsPresented: Bool
    let mode: Mode
    let savedHosts: Set<String>
    let persistedThisContextEmpty: Bool
    var onTitles: (([String]) -> Void)? = nil

    @State private var stagedLabels: [String] = []
    @State private var stagedExpectedTokenCount = 0
    @State private var stagedSelectionIsEmpty = true
    @State private var openedSelectionSignature = ""
    @State private var hostsAtOpen: Set<String> = []

    func body(content: Content) -> some View {
        content
            .onChange(of: pickerIsPresented) { _, isPresented in
                handlePickerPresentation(isPresented)
            }
            .background {
                ScreenTimeTokenLabelProbe(selection: selection) { labels, expected, empty in
                    stagedLabels = labels
                    stagedExpectedTokenCount = expected
                    stagedSelectionIsEmpty = empty
                    if pickerIsPresented {
                        return
                    }
                    onTitles?(labels)
                    guard mode == .persistGlobalHosts else { return }
                    BlockEnforcementManager.shared.applyTokenIdentityProbe(
                        labels: labels,
                        expectedTokenCount: expected,
                        selectionIsEmpty: empty,
                        persistedThisContextEmpty: persistedThisContextEmpty,
                        exceptApps: true,
                        contextAlreadyCommitted: true
                    )
                }
            }
    }

    private func handlePickerPresentation(_ isPresented: Bool) {
        if isPresented {
            openedSelectionSignature = ScreenTimeTokenSelectionSignature.encode(selection)
            hostsAtOpen = savedHosts
            return
        }

        let currentExpected = ScreenTimeTokenSelectionSignature.expectedReadableTokenCount(selection)
        let currentEmpty = ScreenTimeTokenSelectionSignature.isEmpty(selection)
        let stagedHosts = TokenIdentityProbePersistPlanner.stagedCatalogHosts(
            tokenLabels: stagedLabels
        )
        let titles = TokenIdentityProbePersistPlanner.commit(
            stagedLabels: stagedLabels,
            stagedExpectedTokenCount: stagedExpectedTokenCount,
            stagedSelectionIsEmpty: stagedSelectionIsEmpty,
            currentExpectedTokenCount: currentExpected,
            currentSelectionIsEmpty: currentEmpty
        )
        stagedLabels = titles.labels
        stagedExpectedTokenCount = titles.expectedTokenCount
        stagedSelectionIsEmpty = titles.selectionIsEmpty
        onTitles?(titles.labels)

        guard mode == .persistGlobalHosts else { return }

        switch TokenIdentityProbePersistPlanner.dismissAction(
            openedSelectionSignature: openedSelectionSignature,
            currentSelectionSignature: ScreenTimeTokenSelectionSignature.encode(selection)
        ) {
        case .discardUncommitted:
            BlockEnforcementManager.shared.discardUncommittedTokenIdentityHosts(
                stagedHosts: stagedHosts,
                savedHostsBeforeEdit: hostsAtOpen
            )
        case .persistCommitted:
            BlockEnforcementManager.shared.commitStagedTokenIdentityProbe(
                stagedLabels: titles.labels,
                stagedExpectedTokenCount: titles.expectedTokenCount,
                stagedSelectionIsEmpty: titles.selectionIsEmpty,
                currentExpectedTokenCount: currentExpected,
                currentSelectionIsEmpty: currentEmpty,
                persistedThisContextEmpty: persistedThisContextEmpty,
                exceptApps: true
            )
        }
    }
}

extension View {
    func screenTimeTokenIdentityCommitGate(
        selection: FamilyActivitySelection,
        pickerIsPresented: Bool,
        mode: ScreenTimeTokenIdentityCommitGate.Mode,
        savedHosts: Set<String> = [],
        persistedThisContextEmpty: Bool,
        onTitles: (([String]) -> Void)? = nil
    ) -> some View {
        modifier(
            ScreenTimeTokenIdentityCommitGate(
                selection: selection,
                pickerIsPresented: pickerIsPresented,
                mode: mode,
                savedHosts: savedHosts,
                persistedThisContextEmpty: persistedThisContextEmpty,
                onTitles: onTitles
            )
        )
    }
}
#endif
