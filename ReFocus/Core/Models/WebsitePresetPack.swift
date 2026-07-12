import Foundation

struct WebsitePresetPack: Identifiable, Hashable {
    let id: String
    let title: String
    let subtitle: String
    let domains: [String]

    var domainPreview: String {
        domains.prefix(3).joined(separator: " / ")
    }

    static let starterPacks: [WebsitePresetPack] = [
        WebsitePresetPack(
            id: "deep-work",
            title: "Deep work",
            subtitle: "Video and feeds.",
            domains: [
                "youtube.com",
                "reddit.com",
                "x.com",
                "tiktok.com",
                "discord.com"
            ]
        ),
        WebsitePresetPack(
            id: "social-reset",
            title: "Social",
            subtitle: "Feeds and messages.",
            domains: [
                "instagram.com",
                "facebook.com",
                "x.com",
                "tiktok.com",
                "snapchat.com"
            ]
        ),
        WebsitePresetPack(
            id: "entertainment-lockdown",
            title: "Video",
            subtitle: "Streaming and clips.",
            domains: [
                "youtube.com",
                "netflix.com",
                "twitch.tv",
                "hulu.com",
                "disneyplus.com"
            ]
        ),
        WebsitePresetPack(
            id: "news-shopping-guard",
            title: "News and shopping",
            subtitle: "Headlines and carts.",
            domains: [
                "amazon.com",
                "ebay.com",
                "cnn.com",
                "nytimes.com",
                "theverge.com"
            ]
        )
    ]
}
