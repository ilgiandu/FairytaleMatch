import Foundation

/// ATT is requested only after UMP consent and after the player has finished a first level.
@MainActor
enum AdTrackingPromptStore {
    static func shouldOfferAfterWin(progress: LevelProgressStore) -> Bool {
        guard progress.hasSeenTutorial else { return false }
        guard AdConsentCoordinator.shared.didGatherConsent else { return false }
        guard AdMobTrackingAuthorization.isNotDetermined else { return false }
        let clearedAnyStoryLevel =
            progress.primordialClearedCount > 0
            || progress.hasStartedAdventure(AdventureID.shadowSea)
        return clearedAnyStoryLevel
    }
}
