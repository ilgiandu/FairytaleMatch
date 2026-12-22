import Foundation
import Observation
import StoreKit
import UIKit

/// Soft-ask for App Store reviews: Rate ends prompts; Later snoozes; Decline never asks again.
/// (Apple does not report whether a review was actually submitted.)
@Observable
@MainActor
final class AppReviewPromptStore {
    static let shared = AppReviewPromptStore()

    private let completedKey = "gemmatch.review.completed"
    private let snoozeUntilKey = "gemmatch.review.snoozeUntil"
    private let winCountKey = "gemmatch.review.winCount"
    private let lastPromptWinCountKey = "gemmatch.review.lastPromptWinCount"

    /// First offer after this many level wins.
    static let minWinsBeforeFirstPrompt = 3
    /// After “Later”, wait this many extra wins (and the snooze interval).
    static let minWinsBetweenReminders = 5
    /// Snooze length when the user chooses Later.
    static let snoozeInterval: TimeInterval = 14 * 24 * 60 * 60

    private(set) var isCompleted: Bool
    private(set) var winCount: Int
    private(set) var lastPromptWinCount: Int
    private(set) var snoozeUntil: Date?

    private init() {
        isCompleted = UserDefaults.standard.bool(forKey: completedKey)
        winCount = UserDefaults.standard.integer(forKey: winCountKey)
        lastPromptWinCount = UserDefaults.standard.integer(forKey: lastPromptWinCountKey)
        if let ts = UserDefaults.standard.object(forKey: snoozeUntilKey) as? TimeInterval, ts > 0 {
            snoozeUntil = Date(timeIntervalSince1970: ts)
        }
    }

    /// Call after a level win. Returns `true` if the review popup should be shown now.
    @discardableResult
    func registerWinAndShouldPrompt() -> Bool {
        guard !isCompleted else { return false }

        winCount += 1
        UserDefaults.standard.set(winCount, forKey: winCountKey)

        if let snoozeUntil, Date() < snoozeUntil {
            return false
        }

        if lastPromptWinCount == 0 {
            return winCount >= Self.minWinsBeforeFirstPrompt
        }

        return (winCount - lastPromptWinCount) >= Self.minWinsBetweenReminders
    }

    func markPromptPresented() {
        lastPromptWinCount = winCount
        UserDefaults.standard.set(lastPromptWinCount, forKey: lastPromptWinCountKey)
    }

    func userChoseRate() {
        markCompleted()
        requestSystemReview()
    }

    func userChoseLater() {
        markPromptPresented()
        let until = Date().addingTimeInterval(Self.snoozeInterval)
        snoozeUntil = until
        UserDefaults.standard.set(until.timeIntervalSince1970, forKey: snoozeUntilKey)
    }

    func userChoseDecline() {
        markCompleted()
    }

    #if DEBUG
    func debugReset() {
        isCompleted = false
        winCount = 0
        lastPromptWinCount = 0
        snoozeUntil = nil
        UserDefaults.standard.removeObject(forKey: completedKey)
        UserDefaults.standard.removeObject(forKey: snoozeUntilKey)
        UserDefaults.standard.removeObject(forKey: winCountKey)
        UserDefaults.standard.removeObject(forKey: lastPromptWinCountKey)
    }

    /// Force eligibility on next win check (Debug only).
    func debugForceEligibleSoon() {
        isCompleted = false
        UserDefaults.standard.set(false, forKey: completedKey)
        snoozeUntil = nil
        UserDefaults.standard.removeObject(forKey: snoozeUntilKey)
        winCount = max(winCount, Self.minWinsBeforeFirstPrompt)
        UserDefaults.standard.set(winCount, forKey: winCountKey)
        lastPromptWinCount = 0
        UserDefaults.standard.set(0, forKey: lastPromptWinCountKey)
    }
    #endif

    private func markCompleted() {
        isCompleted = true
        UserDefaults.standard.set(true, forKey: completedKey)
        snoozeUntil = nil
        UserDefaults.standard.removeObject(forKey: snoozeUntilKey)
    }

    private func requestSystemReview() {
        guard let scene = UIApplication.shared.connectedScenes
            .compactMap({ $0 as? UIWindowScene })
            .first(where: { $0.activationState == .foregroundActive })
                ?? UIApplication.shared.connectedScenes.compactMap({ $0 as? UIWindowScene }).first
        else { return }
        SKStoreReviewController.requestReview(in: scene)
    }
}
