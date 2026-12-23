import XCTest
@testable import GemMatch

@MainActor
final class GameCenterProgressTests: XCTestCase {
    private var suiteName: String!
    private var defaults: UserDefaults!
    private var store: LevelProgressStore!

    override func setUp() async throws {
        try await super.setUp()
        suiteName = "gemmatch.tests.gamecenter.\(UUID().uuidString)"
        defaults = UserDefaults(suiteName: suiteName)
        defaults.removePersistentDomain(forName: suiteName)
        store = LevelProgressStore(defaults: defaults)
        store.selectAdventure(AdventureID.primordial)
    }

    override func tearDown() async throws {
        defaults.removePersistentDomain(forName: suiteName)
        store = nil
        defaults = nil
        suiteName = nil
        try await super.tearDown()
    }

    func testExistingGameCenterIDsStayUnchanged() {
        XCTAssertEqual(GameCenterIDs.leaderboardTotalStars, "gemmatch.leaderboard.total_stars")
        XCTAssertEqual(GameCenterIDs.leaderboardLevelsCleared, "gemmatch.leaderboard.levels_completed")
        XCTAssertEqual(GameCenterIDs.achievementFirstClear, "gemmatch.achievement.first_clear")
        XCTAssertEqual(GameCenterIDs.achievementStars25, "gemmatch.achievement.stars_25")
        XCTAssertEqual(GameCenterIDs.achievementStars75, "gemmatch.achievement.stars_75")
        XCTAssertEqual(GameCenterIDs.achievementStars150, "gemmatch.achievement.stars_150")
        XCTAssertEqual(GameCenterIDs.achievementCampaignComplete, "gemmatch.achievement.campaign_complete")
        XCTAssertEqual(GameCenterIDs.chapterAchievement(id: 1), "gemmatch.achievement.chapter_1")
        XCTAssertEqual(GameCenterIDs.chapterAchievement(id: 5), "gemmatch.achievement.chapter_5")
    }

    func testShadowChapterAchievementIDsAreNewAndStable() {
        XCTAssertEqual(
            GameCenterIDs.shadowChapterAchievementIDs,
            [
                "gemmatch.achievement.shadow_chapter_1",
                "gemmatch.achievement.shadow_chapter_2",
                "gemmatch.achievement.shadow_chapter_3",
                "gemmatch.achievement.shadow_chapter_4",
                "gemmatch.achievement.shadow_chapter_5"
            ]
        )
    }

    func testStarsAndClearedLevelsCountBothStories() {
        for levelID in 1...10 {
            store.markCleared(levelID, stars: 3)
        }
        store.selectAdventure(AdventureID.shadowSea)
        for levelID in 1...4 {
            store.markCleared(levelID, stars: 2)
        }

        let snapshot = GameCenterProgressSnapshot.make(from: store)
        XCTAssertEqual(snapshot.totalStars, 10 * 3 + 4 * 2)
        XCTAssertEqual(snapshot.levelsCleared, 14)
        XCTAssertTrue(snapshot.firstClear)
        XCTAssertEqual(snapshot.primordialChaptersCleared, [1])
        XCTAssertEqual(snapshot.shadowChaptersCleared, [])
        XCTAssertFalse(snapshot.primordialCampaignComplete)
        XCTAssertEqual(store.stars(for: 1), 2)
        XCTAssertEqual(store.totalStars(for: AdventureID.primordial), 30)
    }

    func testShadowChapterAchievementsUnlockWithSeaOfShadowsProgress() {
        for levelID in 1...50 {
            store.markCleared(levelID, stars: 1)
        }
        store.selectAdventure(AdventureID.shadowSea)
        for levelID in 1...10 {
            store.markCleared(levelID, stars: 3)
        }

        let snapshot = GameCenterProgressSnapshot.make(from: store)
        XCTAssertTrue(snapshot.primordialCampaignComplete)
        XCTAssertEqual(snapshot.shadowChaptersCleared, [1])
        XCTAssertEqual(snapshot.levelsCleared, 60)
        XCTAssertEqual(snapshot.totalStars, 50 + 30)

        let reported = Dictionary(
            snapshot.achievementPercents(
                newlyCompletedChapterID: 1,
                adventureID: AdventureID.shadowSea
            ).map { ($0.id, $0.percent) },
            uniquingKeysWith: { _, last in last }
        )
        XCTAssertEqual(reported[GameCenterIDs.achievementCampaignComplete], 100)
        XCTAssertEqual(reported[GameCenterIDs.chapterAchievement(id: 5)], 100)
        XCTAssertEqual(reported[GameCenterIDs.shadowChapterAchievement(id: 1)], 100)
        XCTAssertNil(reported[GameCenterIDs.shadowChapterAchievement(id: 2)])
        XCTAssertEqual(reported[GameCenterIDs.achievementStars75], 100)
    }

    func testPresentDoesNotDismissAlreadyPresentedGameCenter() {
        XCTAssertTrue(
            GameCenterPresentation.shouldSkipPresenting(
                presenterIsGameCenter: true,
                incomingIsGameCenter: true,
                presenterIsIncoming: false
            )
        )
        XCTAssertFalse(
            GameCenterPresentation.shouldSkipPresenting(
                presenterIsGameCenter: false,
                incomingIsGameCenter: true,
                presenterIsIncoming: false
            )
        )
        XCTAssertTrue(
            GameCenterPresentation.shouldSkipPresenting(
                presenterIsGameCenter: false,
                incomingIsGameCenter: false,
                presenterIsIncoming: true
            )
        )
    }
}
