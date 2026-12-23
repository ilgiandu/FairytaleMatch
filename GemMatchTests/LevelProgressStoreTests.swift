import XCTest
@testable import GemMatch

@MainActor
final class LevelProgressStoreTests: XCTestCase {
    private var suiteName: String!
    private var defaults: UserDefaults!
    private var store: LevelProgressStore!

    override func setUp() async throws {
        try await super.setUp()
        suiteName = "gemmatch.tests.progress.\(UUID().uuidString)"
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

    func testChapterTwoUnlocksAfterClearingLevelTen() {
        XCTAssertTrue(store.isChapterUnlocked(1))
        XCTAssertFalse(store.isChapterUnlocked(2))
        XCTAssertFalse(store.isUnlocked(11))

        for levelID in 1...9 {
            store.markCleared(levelID, stars: 2)
        }
        XCTAssertFalse(store.isChapterCleared(1))
        XCTAssertFalse(store.isChapterUnlocked(2))

        store.markCleared(10, stars: 3)
        XCTAssertTrue(store.isChapterCleared(1))
        XCTAssertTrue(store.isChapterUnlocked(2))
        XCTAssertTrue(store.isUnlocked(11))
        XCTAssertEqual(store.stars(for: 10), 3)
    }

    func testLivesConsumeAndCannotGoNegative() {
        XCTAssertEqual(store.lives, LevelProgressStore.maxLives)
        XCTAssertTrue(store.consumeLife())
        XCTAssertEqual(store.lives, LevelProgressStore.maxLives - 1)

        while store.lives > 0 {
            XCTAssertTrue(store.consumeLife())
        }
        XCTAssertEqual(store.lives, 0)
        XCTAssertFalse(store.consumeLife())
        XCTAssertFalse(store.canPlay)
    }

    func testLivesRegenerateFromSavedTimer() {
        defaults.set(3, forKey: "gemmatch.lives")
        defaults.set(Date().addingTimeInterval(-LevelProgressStore.lifeRegenSeconds - 5).timeIntervalSince1970, forKey: "gemmatch.lifeTimerStart")

        let reloaded = LevelProgressStore(defaults: defaults)
        XCTAssertEqual(reloaded.lives, 4)
    }

    func testIAPLivesCanOverflowSoftCap() {
        store.addLives(3)
        XCTAssertEqual(store.lives, LevelProgressStore.maxLives + 3)
    }

    func testDailyStampStreakIncrementsAndResetsAfterSkip() {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(secondsFromGMT: 0)!
        let day1 = calendar.date(from: DateComponents(year: 2026, month: 12, day: 10))!
        let day2 = calendar.date(from: DateComponents(year: 2026, month: 12, day: 11))!
        let day4 = calendar.date(from: DateComponents(year: 2026, month: 12, day: 13))!

        store.markDailyCleared(stars: 2, date: day1)
        let first = store.registerDailyStampIfNeeded(date: day1, calendar: calendar)
        XCTAssertEqual(first?.stampCount, 1)
        XCTAssertEqual(store.dailyStampCount, 1)

        store.markDailyCleared(stars: 1, date: day2)
        let second = store.registerDailyStampIfNeeded(date: day2, calendar: calendar)
        XCTAssertEqual(second?.stampCount, 2)
        XCTAssertEqual(store.dailyStampCount, 2)

        store.refreshDailyStampStreak(date: day4, calendar: calendar)
        XCTAssertEqual(store.dailyStampCount, 0)
    }
}
