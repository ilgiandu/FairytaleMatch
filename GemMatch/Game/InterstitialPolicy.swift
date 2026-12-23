import Foundation

enum InterstitialPolicy {
    static let minimumInterval: TimeInterval = 3 * 60
    static let firstStoryLevelsWithoutAds = 5
    static let lastShownKey = "gemmatch.ads.lastInterstitialAt"

    static func shouldShow(
        adventureID: String,
        levelID: Int,
        isChapterFinale: Bool,
        lastShownAt: Date?,
        now: Date = Date()
    ) -> Bool {
        if isChapterFinale { return false }

        let isStory = adventureID == AdventureID.primordial || adventureID == AdventureID.shadowSea
        if isStory, levelID <= firstStoryLevelsWithoutAds {
            return false
        }

        if let lastShownAt, now.timeIntervalSince(lastShownAt) < minimumInterval {
            return false
        }
        return true
    }

    static func lastShownAt(defaults: UserDefaults = .standard) -> Date? {
        guard let interval = defaults.object(forKey: lastShownKey) as? Double else { return nil }
        return Date(timeIntervalSince1970: interval)
    }

    static func markShown(now: Date = Date(), defaults: UserDefaults = .standard) {
        defaults.set(now.timeIntervalSince1970, forKey: lastShownKey)
    }
}
