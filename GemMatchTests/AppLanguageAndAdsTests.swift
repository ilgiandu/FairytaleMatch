import XCTest
@testable import GemMatch

@MainActor
final class AppLanguageAndAdsTests: XCTestCase {
    func testSavedLanguageWinsOverDeviceDefault() {
        let suite = "gemmatch.tests.language.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suite)!
        defaults.removePersistentDomain(forName: suite)
        defaults.set(AppLanguagePreference.english.rawValue, forKey: "gemmatch.language")

        let store = AppLanguageStore(defaults: defaults)
        XCTAssertEqual(store.preference, .english)
        XCTAssertEqual(store.languageCode, "en")

        defaults.removePersistentDomain(forName: suite)
    }

    func testFirstLaunchPersistsDeviceLanguage() {
        let suite = "gemmatch.tests.language.first.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suite)!
        defaults.removePersistentDomain(forName: suite)

        let loaded = AppLanguageStore.loadPreference(from: defaults, storageKey: "gemmatch.language")
        XCTAssertEqual(loaded, AppLanguagePreference.preferenceMatchingDevice())
        XCTAssertEqual(defaults.string(forKey: "gemmatch.language"), loaded.rawValue)

        defaults.removePersistentDomain(forName: suite)
    }

    func testInterstitialPolicySkipsEarlyStoryLevelsAndChapterUnlocks() {
        XCTAssertFalse(
            InterstitialPolicy.shouldShow(
                adventureID: AdventureID.primordial,
                levelID: 5,
                isChapterFinale: false,
                lastShownAt: nil
            )
        )
        XCTAssertFalse(
            InterstitialPolicy.shouldShow(
                adventureID: AdventureID.primordial,
                levelID: 10,
                isChapterFinale: true,
                lastShownAt: nil
            )
        )
        XCTAssertTrue(
            InterstitialPolicy.shouldShow(
                adventureID: AdventureID.primordial,
                levelID: 6,
                isChapterFinale: false,
                lastShownAt: nil
            )
        )
    }

    func testInterstitialPolicyEnforcesThreeMinuteCap() {
        let now = Date()
        XCTAssertFalse(
            InterstitialPolicy.shouldShow(
                adventureID: AdventureID.primordial,
                levelID: 8,
                isChapterFinale: false,
                lastShownAt: now.addingTimeInterval(-60),
                now: now
            )
        )
        XCTAssertTrue(
            InterstitialPolicy.shouldShow(
                adventureID: AdventureID.primordial,
                levelID: 8,
                isChapterFinale: false,
                lastShownAt: now.addingTimeInterval(-181),
                now: now
            )
        )
    }
}
