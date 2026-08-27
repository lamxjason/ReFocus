import Foundation
import UserNotifications
#if canImport(UIKit)
import UIKit
#endif

/// Manages local and push notifications for the app
@MainActor
final class NotificationManager: ObservableObject {
    static let shared = NotificationManager()

    // MARK: - Published State

    @Published private(set) var isAuthorized: Bool = false
    @Published private(set) var isDenied: Bool = false

    // MARK: - Notification Categories

    enum Category: String {
        case familyLockRequest = "FAMILY_LOCK_REQUEST"
        case familyLockExpired = "FAMILY_LOCK_EXPIRED"
    }

    enum Action: String {
        case approveLock = "APPROVE_LOCK"
        case rejectLock = "REJECT_LOCK"
    }

    // MARK: - Init

    private init() {
        Task {
            await checkAuthorization()
        }
    }

    // MARK: - Authorization

    func requestAuthorization() async throws {
        let center = UNUserNotificationCenter.current()
        let granted = try await center.requestAuthorization(options: [.alert, .sound, .badge])
        await checkAuthorization()

        if granted {
            await registerCategories()

            #if os(iOS)
            await MainActor.run {
                UIApplication.shared.registerForRemoteNotifications()
            }
            #endif
        }
    }

    func checkAuthorization() async {
        let center = UNUserNotificationCenter.current()
        let settings = await center.notificationSettings()
        switch settings.authorizationStatus {
        case .authorized, .provisional, .ephemeral:
            isAuthorized = true
            isDenied = false
        case .denied:
            isAuthorized = false
            isDenied = true
        case .notDetermined:
            isAuthorized = false
            isDenied = false
        @unknown default:
            isAuthorized = false
            isDenied = false
        }
    }

    // MARK: - Category Registration

    private func registerCategories() async {
        let center = UNUserNotificationCenter.current()

        // Family lock request actions
        let approveAction = UNNotificationAction(
            identifier: Action.approveLock.rawValue,
            title: "Approve",
            options: [.foreground]
        )
        let rejectAction = UNNotificationAction(
            identifier: Action.rejectLock.rawValue,
            title: "Reject",
            options: [.destructive]
        )
        let lockRequestCategory = UNNotificationCategory(
            identifier: Category.familyLockRequest.rawValue,
            actions: [approveAction, rejectAction],
            intentIdentifiers: [],
            options: []
        )

        center.setNotificationCategories([lockRequestCategory])
    }

    // MARK: - Family Notifications

    /// Notify user of incoming lock request
    func notifyLockRequest(from requesterName: String, durationMinutes: Int, lockId: UUID) async {
        guard isAuthorized else { return }

        let content = UNMutableNotificationContent()
        content.title = "Focus Lock Request"
        content.body = "\(requesterName) wants you to focus for \(durationMinutes) minutes"
        content.sound = .default
        content.categoryIdentifier = Category.familyLockRequest.rawValue
        content.userInfo = ["lockId": lockId.uuidString]

        let request = UNNotificationRequest(
            identifier: "lock-request-\(lockId.uuidString)",
            content: content,
            trigger: nil // Deliver immediately
        )

        try? await UNUserNotificationCenter.current().add(request)
    }

    /// Notify user their focus lock has expired
    func notifyLockExpired() async {
        guard isAuthorized else { return }

        let content = UNMutableNotificationContent()
        content.title = "Focus Lock Ended"
        content.body = "Your focus lock has ended."
        content.sound = .default
        content.categoryIdentifier = Category.familyLockExpired.rawValue

        let request = UNNotificationRequest(
            identifier: "lock-expired-\(UUID().uuidString)",
            content: content,
            trigger: nil
        )

        try? await UNUserNotificationCenter.current().add(request)
    }

    // A streak "resets in N hours" warning notification was intentionally
    // removed: loss-framed urgency is a forbidden anxiety pattern
    // (PRODUCT_PRINCIPLES.md — no FOMO-inducing notifications, no streak
    // anxiety). Streaks recover gracefully instead of being defended by fear.

    // MARK: - Stats Notifications

    /// Send notification for streak milestone
    func sendStreakMilestoneNotification(streakDays: Int) {
        guard isAuthorized else { return }

        let content = UNMutableNotificationContent()
        content.title = "Streak Milestone"
        content.body = "\(streakDays) days"
        content.sound = .default

        let request = UNNotificationRequest(
            identifier: "streak-milestone-\(streakDays)",
            content: content,
            trigger: nil
        )

        Task {
            try? await UNUserNotificationCenter.current().add(request)
        }
    }
}
