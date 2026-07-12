// swift-tools-version: 5.9
import PackageDescription

let package = Package(
    name: "ReFocus",
    platforms: [
        .iOS(.v17),
        .macOS(.v14)
    ],
    products: [
        .library(
            name: "ReFocus",
            targets: ["ReFocus"]
        ),
    ],
    targets: [
        .target(
            name: "ReFocus",
            path: "ReFocus/Core/Models",
            exclude: [
                "AccountabilityPartner.swift",
                "DeviceInfo.swift",
                "FamilyGroup.swift",
                "FocusMode.swift",
                "FocusSchedule.swift",
                "HardModeConfig.swift",
                "LocalAppSelection.swift",
                "MotivationalQuotes.swift",
                "RegretWindow.swift",
                "SessionReview.swift",
                "SharedScheduleData.swift",
                "SharedTimerState.swift",
                "SocialModels.swift",
                "UnlockRequest.swift",
                "WebsitePresetPack.swift",
            ],
            sources: [
                "BlockedWebsite.swift",
                "FocusSession.swift",
                "SafariContentBlockerRuleBuilder.swift",
                "WebsiteDomainMatcher.swift",
                "WebsiteSyncMutationPlanner.swift",
            ]
        ),
        .testTarget(
            name: "ReFocusTests",
            dependencies: ["ReFocus"]
        ),
    ]
)
