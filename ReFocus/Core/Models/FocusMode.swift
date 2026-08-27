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
        FocusMode(id: UUID(uuidString: "9D3B7A10-52E4-4C6F-8A1D-000000000002")!, name: "Deep work", icon: "briefcase", color: "F7F8FA", themeGradient: .violet, duration: 90 * 60),
        FocusMode(id: UUID(uuidString: "9D3B7A10-52E4-4C6F-8A1D-000000000003")!, name: "Quiet hour", icon: "moon.fill", color: "F7F8FA", themeGradient: .slate, duration: 45 * 60),
    ]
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

    /// Primary color
    var primaryColor: Color {
        Color(hex: primaryHex)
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
