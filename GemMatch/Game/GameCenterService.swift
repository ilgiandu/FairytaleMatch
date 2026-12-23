import Foundation
import GameKit
import Observation
import UIKit

/// Leaderboard and achievement IDs — create the same identifiers in App Store Connect → Game Center.
/// Existing IDs stay unchanged; Sea of Shadows chapters use the new `shadow_chapter_*` IDs.
enum GameCenterIDs {
    static let leaderboardTotalStars = "gemmatch.leaderboard.total_stars"
    static let leaderboardLevelsCleared = "gemmatch.leaderboard.levels_completed"

    static let achievementFirstClear = "gemmatch.achievement.first_clear"
    static let achievementStars25 = "gemmatch.achievement.stars_25"
    static let achievementStars75 = "gemmatch.achievement.stars_75"
    static let achievementStars150 = "gemmatch.achievement.stars_150"
    static let achievementCampaignComplete = "gemmatch.achievement.campaign_complete"

    static func chapterAchievement(id: Int) -> String {
        "gemmatch.achievement.chapter_\(id)"
    }

    static func shadowChapterAchievement(id: Int) -> String {
        "gemmatch.achievement.shadow_chapter_\(id)"
    }

    /// New App Store Connect achievements required for Sea of Shadows chapters.
    static let shadowChapterAchievementIDs: [String] = (1...5).map { shadowChapterAchievement(id: $0) }
}

/// Scores and achievement progress derived from both playable stories.
struct GameCenterProgressSnapshot: Equatable {
    var totalStars: Int
    var levelsCleared: Int
    var firstClear: Bool
    var primordialChaptersCleared: [Int]
    var shadowChaptersCleared: [Int]
    var primordialCampaignComplete: Bool

    @MainActor
    static func make(from progress: LevelProgressStore) -> GameCenterProgressSnapshot {
        GameCenterProgressSnapshot(
            totalStars: progress.totalStarsAllAdventures,
            levelsCleared: progress.totalClearedLevelsAllAdventures,
            firstClear: progress.totalClearedLevelsAllAdventures > 0,
            primordialChaptersCleared: (1...5).filter {
                progress.isChapterCleared($0, adventureID: AdventureID.primordial)
            },
            shadowChaptersCleared: (1...5).filter {
                progress.isChapterCleared($0, adventureID: AdventureID.shadowSea)
            },
            primordialCampaignComplete: progress.primordialClearedCount
                >= LevelCatalog.all(for: AdventureID.primordial).count
        )
    }

    func achievementPercents(
        newlyCompletedChapterID: Int? = nil,
        adventureID: String? = nil
    ) -> [(id: String, percent: Double)] {
        var items: [(id: String, percent: Double)] = []

        if firstClear {
            items.append((GameCenterIDs.achievementFirstClear, 100))
        }

        items.append((GameCenterIDs.achievementStars25, min(100, Double(totalStars) / 25.0 * 100)))
        items.append((GameCenterIDs.achievementStars75, min(100, Double(totalStars) / 75.0 * 100)))
        items.append((GameCenterIDs.achievementStars150, min(100, Double(totalStars) / 150.0 * 100)))

        for chapterID in primordialChaptersCleared {
            items.append((GameCenterIDs.chapterAchievement(id: chapterID), 100))
        }
        for chapterID in shadowChaptersCleared {
            items.append((GameCenterIDs.shadowChapterAchievement(id: chapterID), 100))
        }

        if let newlyCompletedChapterID {
            if adventureID == AdventureID.shadowSea {
                items.append((GameCenterIDs.shadowChapterAchievement(id: newlyCompletedChapterID), 100))
            } else if adventureID == nil || adventureID == AdventureID.primordial {
                items.append((GameCenterIDs.chapterAchievement(id: newlyCompletedChapterID), 100))
            }
        }

        if primordialCampaignComplete {
            items.append((GameCenterIDs.achievementCampaignComplete, 100))
        }

        return items
    }
}

/// Presentation rules: never dismiss a view that is already on screen.
enum GameCenterPresentation {
    static func shouldSkipPresenting(
        presenterIsGameCenter: Bool,
        incomingIsGameCenter: Bool,
        presenterIsIncoming: Bool
    ) -> Bool {
        if presenterIsIncoming { return true }
        return presenterIsGameCenter && incomingIsGameCenter
    }
}

@Observable
@MainActor
final class GameCenterService: NSObject {
    static let shared = GameCenterService()

    private(set) var isAuthenticated = false
    private(set) var displayName: String?
    private(set) var lastErrorMessage: String?
    private(set) var isAuthenticating = false

    private var pendingAuthViewController: UIViewController?

    private override init() {
        super.init()
    }

    func start() {
        guard !isAuthenticating else { return }
        isAuthenticating = true
        lastErrorMessage = nil

        GKLocalPlayer.local.authenticateHandler = { [weak self] viewController, error in
            Task { @MainActor in
                guard let self else { return }
                self.isAuthenticating = false

                if let viewController {
                    self.pendingAuthViewController = viewController
                    self.present(viewController)
                    return
                }

                if let error {
                    self.isAuthenticated = false
                    self.displayName = nil
                    self.lastErrorMessage = error.localizedDescription
                    return
                }

                self.isAuthenticated = GKLocalPlayer.local.isAuthenticated
                self.displayName = GKLocalPlayer.local.isAuthenticated
                    ? GKLocalPlayer.local.displayName
                    : nil
                self.lastErrorMessage = nil

                if self.isAuthenticated {
                    self.configureAccessPoint()
                }
            }
        }
    }

    func presentDashboard() {
        guard isAuthenticated else {
            start()
            return
        }

        let vc = GKGameCenterViewController(state: .dashboard)
        vc.gameCenterDelegate = self
        present(vc)
    }

    func presentLeaderboards() {
        guard isAuthenticated else {
            start()
            return
        }

        let vc = GKGameCenterViewController(state: .leaderboards)
        vc.gameCenterDelegate = self
        present(vc)
    }

    func syncProgress(
        from progress: LevelProgressStore,
        newlyCompletedChapterID: Int? = nil,
        adventureID: String? = nil
    ) {
        guard isAuthenticated else { return }

        Task {
            await submitLeaderboards(progress: progress)
            await reportAchievements(
                progress: progress,
                newlyCompletedChapterID: newlyCompletedChapterID,
                adventureID: adventureID
            )
        }
    }

    private func submitLeaderboards(progress: LevelProgressStore) async {
        let snapshot = GameCenterProgressSnapshot.make(from: progress)
        do {
            try await GKLeaderboard.submitScore(
                snapshot.totalStars,
                context: 0,
                player: GKLocalPlayer.local,
                leaderboardIDs: [GameCenterIDs.leaderboardTotalStars]
            )
            try await GKLeaderboard.submitScore(
                snapshot.levelsCleared,
                context: 0,
                player: GKLocalPlayer.local,
                leaderboardIDs: [GameCenterIDs.leaderboardLevelsCleared]
            )
        } catch {
            lastErrorMessage = error.localizedDescription
        }
    }

    private func reportAchievements(
        progress: LevelProgressStore,
        newlyCompletedChapterID: Int?,
        adventureID: String?
    ) async {
        let snapshot = GameCenterProgressSnapshot.make(from: progress)
        let planned = snapshot.achievementPercents(
            newlyCompletedChapterID: newlyCompletedChapterID,
            adventureID: adventureID ?? progress.activeAdventureID
        )
        let achievements = planned.map { percentAchievement($0.id, percent: $0.percent) }

        guard !achievements.isEmpty else { return }
        do {
            try await GKAchievement.report(achievements)
        } catch {
            lastErrorMessage = error.localizedDescription
        }
    }

    private func percentAchievement(_ id: String, percent: Double) -> GKAchievement {
        let achievement = GKAchievement(identifier: id)
        achievement.percentComplete = percent
        achievement.showsCompletionBanner = percent >= 100
        return achievement
    }

    private func configureAccessPoint() {
        GKAccessPoint.shared.location = .topLeading
        GKAccessPoint.shared.showHighlights = false
        GKAccessPoint.shared.isActive = false
    }

    private func present(_ viewController: UIViewController) {
        guard let presenter = topViewController() else {
            pendingAuthViewController = viewController
            return
        }

        if GameCenterPresentation.shouldSkipPresenting(
            presenterIsGameCenter: presenter is GKGameCenterViewController,
            incomingIsGameCenter: viewController is GKGameCenterViewController,
            presenterIsIncoming: presenter === viewController
        ) {
            return
        }

        // Present on the topmost controller. Dismissing here would close ads, sheets, or Game Center itself.
        presenter.present(viewController, animated: true)
    }

    private func topViewController() -> UIViewController? {
        let scenes = UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }
        let window = scenes
            .flatMap(\.windows)
            .first(where: \.isKeyWindow)
            ?? scenes.first?.windows.first
        guard var top = window?.rootViewController else { return nil }
        while let presented = top.presentedViewController, !presented.isBeingDismissed {
            top = presented
        }
        return top
    }
}

extension GameCenterService: GKGameCenterControllerDelegate {
    nonisolated func gameCenterViewControllerDidFinish(_ gameCenterViewController: GKGameCenterViewController) {
        Task { @MainActor in
            gameCenterViewController.dismiss(animated: true)
        }
    }
}
