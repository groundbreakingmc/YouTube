/// UserDefaults keys of app settings.
enum SettingsKey {
    static let onboardingCompleted = "onboarding.completed"
    static let seekStep = "player.seekStep"
    static let backgroundPlayback = "player.backgroundPlayback"
    static let pictureInPicture = "player.pictureInPicture"
    static let returnDislike = "returnDislike.enabled"

    static func skipMode(_ category: SponsorCategory) -> String {
        "sponsorBlock.\(category.rawValue)"
    }
}
