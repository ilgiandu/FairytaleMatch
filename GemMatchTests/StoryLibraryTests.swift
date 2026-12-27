import XCTest
@testable import GemMatch

@MainActor
final class StoryLibraryTests: XCTestCase {
    private var suiteName: String!
    private var defaults: UserDefaults!
    private var store: LevelProgressStore!

    override func setUp() async throws {
        try await super.setUp()
        suiteName = "gemmatch.tests.library.\(UUID().uuidString)"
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

    func testDuoOpenLandscapeShelfFitsTheCanvasWithTheRegularMargin() {
        XCTAssertEqual(LibraryShelfLayout.horizontalPadding(regularWidth: true), 28)
        XCTAssertEqual(LibraryShelfLayout.horizontalPadding(regularWidth: false), 20)
        let duoCanvas: CGFloat = 867
        let column = LibraryShelfLayout.splitColumnWidth(canvasWidth: duoCanvas, regularWidth: true)
        XCTAssertEqual(column, 395.5, accuracy: 0.01)
        XCTAssertEqual(column * 2 + 20 + 56, duoCanvas, accuracy: 0.01)
        XCTAssertGreaterThan(column, 320)
    }

    func testShadowSeaBookIsOnTheShelfAsAPreviewWhileLocked() {
        XCTAssertFalse(store.isAdventurePlayable(id: AdventureID.shadowSea))

        let volumes = LibraryVolume.available(progress: store)
        XCTAssertEqual(volumes.map(\.adventureID), [AdventureID.primordial, AdventureID.shadowSea])
        XCTAssertFalse(volumes.contains { $0.adventureID == AdventureID.emberPeaks })
        XCTAssertFalse(volumes.contains { $0.adventureID == AdventureID.jadeGrove })

        let shadow = volumes.first { $0.adventureID == AdventureID.shadowSea }
        XCTAssertEqual(shadow?.alwaysOnShelf, true)
        XCTAssertEqual(shadow?.coverAsset, "LibraryBookShadowSea")
        XCTAssertFalse(shadow?.isReadable(progress: store) ?? true)
        XCTAssertTrue(LibraryStoryPage.build(adventureID: AdventureID.shadowSea, progress: store).isEmpty)
    }

    func testShadowSeaBookBecomesReadableAfterItsFirstChapter() {
        for levelID in 1...50 {
            store.markCleared(levelID, stars: 1)
        }
        XCTAssertTrue(store.isAdventurePlayable(id: AdventureID.shadowSea))

        store.selectAdventure(AdventureID.shadowSea)
        for levelID in 1...10 {
            store.markCleared(levelID, stars: 2)
        }

        let shadow = LibraryVolume.available(progress: store).first { $0.adventureID == AdventureID.shadowSea }
        XCTAssertTrue(shadow?.isReadable(progress: store) ?? false)
        XCTAssertFalse(LibraryStoryPage.build(adventureID: AdventureID.shadowSea, progress: store).isEmpty)
        XCTAssertEqual(store.stars(for: 1), 2)
        XCTAssertEqual(store.clearedChapterCount(for: AdventureID.primordial), 5)
    }
}
