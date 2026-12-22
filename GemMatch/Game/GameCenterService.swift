import Foundation
import GameKit
import Observation
import UIKit

/// Leaderboard and achievement IDs — create the same identifiers in App Store Connect → Game Center.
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

    func syncProgress(from progress: LevelProgressStore, newlyCompletedChapterID: Int? = nil) {
        guard isAuthenticated else { return }

        Task {
            await submitLeaderboards(progress: progress)
            await reportAchievements(progress: progress, newlyCompletedChapterID: newlyCompletedChapterID)
        }
    }

    private func submitLeaderboards(progress: LevelProgressStore) async {
        do {
            try await GKLeaderboard.submitScore(
                progress.primordialTotalStars,
                context: 0,
                player: GKLocalPlayer.local,
                leaderboardIDs: [GameCenterIDs.leaderboardTotalStars]
            )
            try await GKLeaderboard.submitScore(
                progress.primordialClearedCount,
                context: 0,
                player: GKLocalPlayer.local,
                leaderboardIDs: [GameCenterIDs.leaderboardLevelsCleared]
            )
        } catch {
            lastErrorMessage = error.localizedDescription
        }
    }

    private func reportAchievements(progress: LevelProgressStore, newlyCompletedChapterID: Int?) async {
        var achievements: [GKAchievement] = []

        if progress.primordialClearedCount > 0 {
            achievements.append(percentAchievement(GameCenterIDs.achievementFirstClear, percent: 100))
        }

        let stars = progress.primordialTotalStars
        achievements.append(percentAchievement(GameCenterIDs.achievementStars25, percent: min(100, Double(stars) / 25.0 * 100)))
        achievements.append(percentAchievement(GameCenterIDs.achievementStars75, percent: min(100, Double(stars) / 75.0 * 100)))
        achievements.append(percentAchievement(GameCenterIDs.achievementStars150, percent: min(100, Double(stars) / 150.0 * 100)))

        for chapterID in 1...5 where progress.isChapterCleared(chapterID, adventureID: AdventureID.primordial) {
            achievements.append(percentAchievement(GameCenterIDs.chapterAchievement(id: chapterID), percent: 100))
        }

        if let newlyCompletedChapterID, progress.activeAdventureID == AdventureID.primordial {
            achievements.append(percentAchievement(GameCenterIDs.chapterAchievement(id: newlyCompletedChapterID), percent: 100))
        }

        if progress.primordialClearedCount >= LevelCatalog.all(for: AdventureID.primordial).count {
            achievements.append(percentAchievement(GameCenterIDs.achievementCampaignComplete, percent: 100))
        }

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
        if presenter.presentedViewController != nil {
            presenter.dismiss(animated: false) {
                presenter.present(viewController, animated: true)
            }
        } else {
            presenter.present(viewController, animated: true)
        }
    }

    private func topViewController() -> UIViewController? {
        let scenes = UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }
        let window = scenes
            .flatMap(\.windows)
            .first(where: \.isKeyWindow)
            ?? scenes.first?.windows.first
        guard var top = window?.rootViewController else { return nil }
        while let presented = top.presentedViewController {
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
