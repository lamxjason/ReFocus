import Foundation
import SwiftUI
#if os(iOS)
import FamilyControls
#endif

/// A saved focus mode with duration and block settings
struct FocusMode: Identifiable, Codable, Equatable {
    var id: UUID
    var name: String
    var icon: String // SF Symbol name
    var color: String // Hex color (legacy, kept for backward compatibility)
    var themeGradient: ThemeGradient? // New gradient system
    var duration: TimeInterval // in seconds
    var isStrictMode: Bool
    var createdAt: Date
    var lastUsedAt: Date?

    // App selection is device-specific and stored separately
    #if os(iOS)
    var appSelectionData: Data? // Encoded FamilyActivitySelection
    #endif

    // Website domains to block (synced)
    var websiteDomains: [String]

    init(
        id: UUID = UUID(),
        name: String,
        icon: String = "timer",
        color: String = "F7F8FA",
        themeGradient: ThemeGradient? = nil,
        duration: TimeInterval = 25 * 60,
        isStrictMode: Bool = false,
        websiteDomains: [String] = []
    ) {
        self.id = id
        self.name = name
        self.icon = icon
        self.color = color
        self.themeGradient = themeGradient
        self.duration = duration
        self.isStrictMode = isStrictMode
        self.websiteDomains = websiteDomains
        self.createdAt = Date()
        #if os(iOS)
        self.appSelectionData = nil
        #endif
    }

    /// Get the effective gradient (falls back to color-based gradient if themeGradient not set)
    var effectiveGradient: ThemeGradient {
        if let gradient = themeGradient {
            return gradient
        }
        // Map legacy hex colors to gradients
        return ThemeGradient.from(hex: color)
    }

    /// Primary color for the mode
    var primaryColor: Color {
        Color(hex: effectiveGradient.primaryHex)
    }

    /// User-facing name. Keeps old synced/local mode names compatible while removing
    /// early experimental copy from the main UI.
    var displayName: String {
        switch name {
        case "Quick Focus":
            return "Focus"
        case "Deep Work":
            return "Deep work"
        case "Dream Session":
            return "Quiet hour"
        default:
            return name
        }
    }

    /// Rich gradient for backgrounds
    var gradient: LinearGradient {
        effectiveGradient.gradient
    }

    /// Subtle gradient for cards
    var cardGradient: LinearGradient {
        effectiveGradient.cardGradient
    }

    /// Create a duplicate of this mode with a new ID and modified name
    func duplicate() -> FocusMode {
        var copy = self
        copy.id = UUID()
        copy.name = "\(name) Copy"
        copy.createdAt = Date()
        copy.lastUsedAt = nil
        return copy
    }

    var durationFormatted: String {
        let hours = Int(duration) / 3600
        let minutes = (Int(duration) % 3600) / 60

        if hours > 0 && minutes > 0 {
            return "\(hours)h \(minutes)m"
        } else if hours > 0 {
            return "\(hours)h"
        } else {
            return "\(minutes)m"
        }
    }

    #if os(iOS)
    var appSelection: FamilyActivitySelection? {
        guard let data = appSelectionData else { return nil }
        return try? JSONDecoder().decode(FamilyActivitySelection.self, from: data)
    }

    mutating func setAppSelection(_ selection: FamilyActivitySelection) {
        appSelectionData = try? JSONEncoder().encode(selection)
    }
    #endif

    // Default modes.
    //
    // These presets use FIXED ids so every device seeds identical rows. With
    // per-device random ids, a second device's defaults collided with the
    // server's UNIQUE(user_id, name) on push — permanent duplicates in the
    // mode picker plus a never-resolving sync failure. Fixed ids make the
    // cross-device upserts converge on the same rows instead.
    static let defaults: [FocusMode] = [
        FocusMode(id: UUID(uuidString: "9D3B7A10-52E4-4C6F-8A1D-000000000001")!, name: "Focus", icon: "timer", color: "F7F8FA", themeGradient: .amber, duration: 25 * 60),
        FocusMode(id: UUID(uuidString: "9D3B7A10-52E4-4C6F-8A1D-000000000002")!, name: "Deep work", icon: "lock.fill", color: "F7F8FA", themeGradient: .violet, duration: 90 * 60, isStrictMode: true),
        FocusMode(id: UUID(uuidString: "9D3B7A10-52E4-4C6F-8A1D-000000000003")!, name: "Quiet hour", icon: "moon.fill", color: "F7F8FA", themeGradient: .slate, duration: 45 * 60),
    ]
}

struct FocusModeStarterKit: Identifiable, Hashable {
    let id: String
    let title: String
    let subtitle: String
    let icon: String
    let themeGradient: ThemeGradient
    let duration: TimeInterval
    let isStrictMode: Bool
    let websiteDomains: [String]

    var durationLabel: String {
        let minutes = Int(duration) / 60
        if minutes >= 60 {
            let hours = minutes / 60
            let remainder = minutes % 60
            return remainder == 0 ? "\(hours)h" : "\(hours)h \(remainder)m"
        }
        return "\(minutes)m"
    }

    var domainPreview: String {
        websiteDomains.prefix(3).joined(separator: " / ")
    }

    func makeMode() -> FocusMode {
        FocusMode(
            name: title,
            icon: icon,
            color: themeGradient.primaryHex,
            themeGradient: themeGradient,
            duration: duration,
            isStrictMode: isStrictMode,
            websiteDomains: websiteDomains
        )
    }

    static let starterKits: [FocusModeStarterKit] = [
        FocusModeStarterKit(
            id: "deep-work-sprint",
            title: "Deep work",
            subtitle: "Long creative work.",
            icon: "timer",
            themeGradient: .violet,
            duration: 90 * 60,
            isStrictMode: true,
            websiteDomains: [
                "youtube.com",
                "reddit.com",
                "x.com",
                "tiktok.com",
                "discord.com"
            ]
        ),
        FocusModeStarterKit(
            id: "study-guard",
            title: "Study",
            subtitle: "Study without feeds.",
            icon: "book.closed.fill",
            themeGradient: .ocean,
            duration: 50 * 60,
            isStrictMode: false,
            websiteDomains: [
                "youtube.com",
                "instagram.com",
                "tiktok.com",
                "reddit.com",
                "netflix.com"
            ]
        ),
        FocusModeStarterKit(
            id: "social-reset",
            title: "Social",
            subtitle: "Social apps off.",
            icon: "person.2.slash",
            themeGradient: .rose,
            duration: 30 * 60,
            isStrictMode: true,
            websiteDomains: [
                "instagram.com",
                "facebook.com",
                "x.com",
                "tiktok.com",
                "snapchat.com"
            ]
        ),
        FocusModeStarterKit(
            id: "admin-sweep",
            title: "Admin",
            subtitle: "Shopping and news off.",
            icon: "tray.full.fill",
            themeGradient: .amber,
            duration: 25 * 60,
            isStrictMode: false,
            websiteDomains: [
                "amazon.com",
                "ebay.com",
                "cnn.com",
                "nytimes.com",
                "theverge.com"
            ]
        )
    ]
}

/// Available icons for focus modes
enum FocusModeIcon: String, CaseIterable {
    case moonStars = "moon"
    case sparkles = "sparkles"
    case wand = "pencil"
    case target = "target"
    case mountain = "flag"
    case sunrise = "sun.max"
    case brain = "timer"
    case bolt = "bolt.fill"
    case flame = "flame"
    case book = "book.closed"
    case briefcase = "briefcase"
    case code = "curlybraces"

    var displayName: String {
        switch self {
        case .moonStars: return "Dreams"
        case .sparkles: return "Magic"
        case .wand: return "Create"
        case .target: return "Focus"
        case .mountain: return "Goals"
        case .sunrise: return "New Day"
        case .brain: return "Deep"
        case .bolt: return "Quick"
        case .flame: return "Intense"
        case .book: return "Study"
        case .briefcase: return "Work"
        case .code: return "Code"
        }
    }
}

/// Rich gradient color presets for focus modes and schedules
enum ThemeGradient: String, CaseIterable, Codable {
    case violet = "violet"
    case indigo = "indigo"
    case ocean = "ocean"
    case teal = "teal"
    case emerald = "emerald"
    case amber = "amber"
    case sunset = "sunset"
    case rose = "rose"
    case slate = "slate"
    case aurora = "aurora"

    /// Primary color (used for rare mode metadata, never global chrome)
    var primaryHex: String {
        switch self {
        case .violet: return "F7F8FA"
        case .indigo: return "F7F8FA"
        case .ocean: return "F7F8FA"
        case .teal: return "F7F8FA"
        case .emerald: return "F7F8FA"
        case .amber: return "F7F8FA"
        case .sunset: return "F7F8FA"
        case .rose: return "F7F8FA"
        case .slate: return "F7F8FA"
        case .aurora: return "F7F8FA"
        }
    }

    /// Secondary color for gradient
    var secondaryHex: String {
        switch self {
        case .violet: return "A8ADB7"
        case .indigo: return "A8ADB7"
        case .ocean: return "A8ADB7"
        case .teal: return "A8ADB7"
        case .emerald: return "A8ADB7"
        case .amber: return "A8ADB7"
        case .sunset: return "A8ADB7"
        case .rose: return "A8ADB7"
        case .slate: return "A8ADB7"
        case .aurora: return "A8ADB7"
        }
    }

    /// Tertiary color for rich gradients
    var tertiaryHex: String {
        switch self {
        case .violet: return "6F7580"
        case .indigo: return "6F7580"
        case .ocean: return "82AFFF"
        case .teal: return "6F7580"
        case .emerald: return "6F7580"
        case .amber: return "6F7580"
        case .sunset: return "6F7580"
        case .rose: return "6F7580"
        case .slate: return "6F7580"
        case .aurora: return "82AFFF"
        }
    }

    var displayName: String {
        switch self {
        case .violet: return "White"
        case .indigo: return "Steel"
        case .ocean: return "Blue"
        case .teal: return "Mist"
        case .emerald: return "Paper"
        case .amber: return "Graphite"
        case .sunset: return "Slate"
        case .rose: return "Dust"
        case .slate: return "Ink"
        case .aurora: return "Signal"
        }
    }

    /// Primary color
    var primaryColor: Color {
        Color(hex: primaryHex)
    }

    /// Rich gradient for backgrounds
    var gradient: LinearGradient {
        LinearGradient(
            colors: [
                Color(hex: primaryHex),
                Color(hex: secondaryHex).opacity(0.8),
                Color(hex: tertiaryHex).opacity(0.6)
            ],
            startPoint: .topLeading,
            endPoint: .bottomTrailing
        )
    }

    /// Subtle gradient for cards
    var cardGradient: LinearGradient {
        LinearGradient(
            colors: [
                Color(hex: primaryHex).opacity(0.3),
                Color(hex: secondaryHex).opacity(0.15),
                Color.clear
            ],
            startPoint: .topLeading,
            endPoint: .bottomTrailing
        )
    }

    /// Map a hex color to the closest ThemeGradient
    static func from(hex: String) -> ThemeGradient {
        let upperHex = hex.uppercased()
        switch upperHex {
        case "8B5CF6", "A78BFA", "C4B5FD": return .violet
        case "6366F1", "818CF8", "A5B4FC": return .indigo
        case "3B82F6", "60A5FA", "93C5FD": return .ocean
        case "14B8A6", "5EEAD4", "99F6E4", "06B6D4": return .ocean
        case "10B981", "34D399", "6EE7B7": return .slate
        case "F59E0B", "FCD34D", "FDE68A": return .amber
        case "F97316", "FB923C", "FDBA74": return .sunset
        case "F43F5E", "FB7185", "FDA4AF", "EF4444", "EC4899": return .rose
        case "64748B", "94A3B8", "CBD5E1": return .slate
        default: return .violet // Default to the neutral stone treatment.
        }
    }
}

/// Legacy color support - maps to ThemeGradient
enum FocusModeColor: String, CaseIterable {
    case purple = "8B5CF6"
    case blue = "3B82F6"
    case cyan = "06B6D4"
    case green = "10B981"
    case yellow = "F59E0B"
    case orange = "F97316"
    case red = "EF4444"
    case pink = "EC4899"

    var displayName: String {
        switch self {
        case .purple: return "Stone"
        case .blue: return "Fog"
        case .cyan: return "Glass"
        case .green: return "Slate"
        case .yellow: return "Brass"
        case .orange: return "Clay"
        case .red: return "Dust"
        case .pink: return "Blush"
        }
    }

    /// Convert to ThemeGradient
    var themeGradient: ThemeGradient {
        switch self {
        case .purple: return .violet
        case .blue: return .ocean
        case .cyan: return .ocean
        case .green: return .slate
        case .yellow: return .amber
        case .orange: return .sunset
        case .red: return .rose
        case .pink: return .rose
        }
    }
}
