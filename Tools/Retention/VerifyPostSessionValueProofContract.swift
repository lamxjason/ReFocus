import Foundation

enum PostSessionValueProofContractError: Error, CustomStringConvertible {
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
        throw PostSessionValueProofContractError.missingFile(path)
    }
    return try String(contentsOf: url, encoding: .utf8)
}

func require(_ condition: @autoclosure () -> Bool, _ message: String) throws {
    guard condition() else {
        throw PostSessionValueProofContractError.missingContract(message)
    }
}

do {
    let review = try source("ReFocus/Features/Timer/SessionReviewView.swift")
    let reviewManager = try source("ReFocus/Core/Managers/SessionReviewManager.swift")
    let focus = try source("ReFocus/Features/Timer/FocusSessionView.swift")
    let macFocus = try source("ReFocus/Platform/macOS/MacFocusView.swift")
    let timerSync = try source("ReFocus/Core/Managers/TimerSyncManager.swift")
    let references = try source("MOBBIN_REFERENCES.md")
    let developmentStatus = try source("DEVELOPMENT_STATUS.md")
    let designQA = try source("DESIGN_QA.md")

    try require(
        review.contains("let session: FocusSession?") &&
            review.contains("@StateObject private var reviewManager = SessionReviewManager.shared") &&
            review.contains("reviewManager.saveReview(") &&
            review.contains("valueProofSection") &&
            review.contains(#"title: "Protected""#) &&
            review.contains("Sites and apps stayed out of the way."),
        "SessionReviewView must accept a FocusSession, save through SessionReviewManager, and show a protection value proof section."
    )

    try require(
        reviewManager.contains("final class SessionReviewManager") &&
            reviewManager.contains("@Published private(set) var sessionReviews: [SessionReview] = []") &&
            reviewManager.contains("func saveReview(") &&
            reviewManager.contains("sessionReviews.removeAll { $0.sessionId == sessionId }") &&
            reviewManager.contains("UserDefaults.standard.set(data, forKey: Self.reviewsKey)"),
        "SessionReviewManager must persist calm session reviews independently from retired Companion gameplay."
    )

    try require(
        review.contains("sessionDurationText") &&
            review.contains("session?.blockedAppCount") &&
            review.contains("session?.blockedWebsiteCount") &&
            review.contains("protectedTargetText") &&
            review.contains("session.blockedWebsites.prefix(6)") &&
            review.contains("protectedDomainChip"),
        "Post-session review must show focused time, protected app/site counts, and protected website domains from the real session."
    )

    try require(
        review.contains("session?.isHardMode == true") &&
            review.contains("Hard Mode was on.") &&
            review.contains("session?.wasCompleted == false") &&
            review.contains(#"title: "Activity""#) &&
            review.contains("Saved in Activity."),
        "Post-session value proof must expose completion state, strict-mode state, and Activity-record proof."
    )

    try require(
        focus.contains("@State private var sessionForReview: FocusSession?") &&
            focus.contains("@State private var sessionIdsPromptedForReview: Set<UUID> = []") &&
            focus.contains("SessionReviewView(session: sessionForReview, modeColor: modeColor)") &&
            focus.contains(".onReceive(timerSyncManager.$lastFinalizedSession)") &&
            focus.contains("presentSessionReviewIfNeeded(for: session)") &&
            focus.contains("sessionForReview = session") &&
            focus.contains("sessionIdsPromptedForReview.insert(session.id)"),
        "FocusSessionView must pass both local and synced finalized sessions into the review sheet without duplicate prompts."
    )

    try require(
        macFocus.contains("@State private var sessionForReview: FocusSession?") &&
            macFocus.contains("@State private var sessionIdsPromptedForReview: Set<UUID> = []") &&
            macFocus.contains("SessionReviewView(session: sessionForReview, modeColor: modeColor)") &&
            macFocus.contains(".onReceive(timerSyncManager.$lastFinalizedSession)") &&
            macFocus.contains("presentSessionReviewIfNeeded(for: session)") &&
            macFocus.contains("sessionForReview = session") &&
            macFocus.contains("sessionIdsPromptedForReview.insert(session.id)"),
        "MacFocusView must pass local and synced finalized sessions into the same value-proof review sheet."
    )

    try require(
        timerSync.contains("@Published private(set) var lastFinalizedSession: FocusSession?") &&
            timerSync.contains("lastFinalizedSession = session") &&
            timerSync.contains("await FocusSessionSyncManager.shared.fetchSession(id: sessionId)"),
        "TimerSyncManager must publish finalized synced sessions after recording and syncing them."
    )

    try require(
        references.contains("Post-Session Value Proof") &&
            references.contains("39f2d547-ea42-481a-b4b9-1134969724b2") &&
            references.contains("c56f5aca-074c-4354-bf58-8e6ebc18c7d5") &&
            references.contains("c199f9a9-7a91-4795-8ba5-5a3c24847009") &&
            references.contains("d88386b4-4334-4f55-8782-b5c478c6b8c8") &&
            references.contains("b6e7e249-e9e2-4802-8a15-80faf76a4770") &&
            references.contains("a2502694-10b9-4ab2-9116-fd54cd9bd49b"),
        "Mobbin reference ledger must record the fresh post-session value proof references."
    )

    try require(
        developmentStatus.contains("Post-session value proof") &&
            developmentStatus.contains("Protected") &&
            developmentStatus.contains("VerifyPostSessionValueProofContract.swift"),
        "DEVELOPMENT_STATUS.md must record the post-session value proof work and verifier."
    )

    try require(
        designQA.contains("VerifyPostSessionValueProofContract.swift") &&
            designQA.contains("SessionReviewView` now exposes `Protected`"),
        "DESIGN_QA.md must record the post-session value proof verifier."
    )

    print("Post-session value proof verified: review recaps now use real session protection proof and synced timer finalization feeds the same worth-it loop.")
} catch {
    let message = "Post-session value proof verification failed: \(error)\n"
    FileHandle.standardError.write(Data(message.utf8))
    exit(1)
}
