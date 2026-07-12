import Foundation

/// Post-session review data
struct SessionReview: Codable, Identifiable, Equatable {
    var id: UUID = UUID()
    var sessionId: UUID
    var reviewedAt: Date = Date()

    /// What the user worked on (brief description)
    var whatWorkedOn: String

    /// "Was it worth it?" rating (1-5)
    var worthItRating: Int

    /// Tags for categorization
    var tags: [String]

    /// Optional notes
    var notes: String?

    // MARK: - Computed Properties

    /// Whether this was considered a productive session (rating >= 4)
    var wasProductive: Bool {
        worthItRating >= 4
    }

    /// Rating as a descriptive string
    var ratingDescription: String {
        switch worthItRating {
        case 1: return "Not worth it"
        case 2: return "Barely worth it"
        case 3: return "Somewhat worth it"
        case 4: return "Worth it"
        case 5: return "Totally worth it"
        default: return "Unknown"
        }
    }
}

// MARK: - Predefined Tags

enum SessionTag: String, CaseIterable, Identifiable {
    case deepWork = "Deep Work"
    case meeting = "Meeting"
    case learning = "Learning"
    case creative = "Creative"
    case admin = "Admin"
    case communication = "Communication"
    case planning = "Planning"
    case coding = "Coding"
    case writing = "Writing"
    case research = "Research"

    var id: String { rawValue }

    var icon: String {
        switch self {
        case .deepWork: return "timer"
        case .meeting: return "person.2"
        case .learning: return "book"
        case .creative: return "paintbrush"
        case .admin: return "folder"
        case .communication: return "envelope"
        case .planning: return "list.bullet.clipboard"
        case .coding: return "curlybraces"
        case .writing: return "pencil"
        case .research: return "magnifyingglass"
        }
    }
}
