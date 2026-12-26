import XCTest
@testable import GemMatch

@MainActor
final class StoreKitApplyTests: XCTestCase {
    private var suiteName: String!
    private var defaults: UserDefaults!
    private var progress: LevelProgressStore!
    private var store: StoreKitService!

    override func setUp() async throws {
        try await super.setUp()
        suiteName = "gemmatch.tests.iap.\(UUID().uuidString)"
        defaults = UserDefaults(suiteName: suiteName)
        defaults.removePersistentDomain(forName: suiteName)
        progress = LevelProgressStore(defaults: defaults)
        store = StoreKitService(defaults: defaults, startListener: false)
    }

    override func tearDown() async throws {
        defaults.removePersistentDomain(forName: suiteName)
        store = nil
        progress = nil
        defaults = nil
        suiteName = nil
        try await super.tearDown()
    }

    func testApplyLivesPackOncePerTransaction() {
        let startLives = progress.lives
        XCTAssertTrue(store.applyIfNeeded(transactionID: 11, productID: .livesPack3, to: progress))
        XCTAssertEqual(progress.lives, startLives + IAPProductID.livesPackAmount)

        XCTAssertFalse(store.applyIfNeeded(transactionID: 11, productID: .livesPack3, to: progress))
        XCTAssertEqual(progress.lives, startLives + IAPProductID.livesPackAmount)
        XCTAssertTrue(store.hasProcessed(11))
    }

    func testApplyBoosterPacks() {
        let startMoves = progress.boosterCount(.extraMoves)
        let startBombs = progress.boosterCount(.bombPack)
        let startColor = progress.boosterCount(.colorBlast)

        XCTAssertTrue(store.applyIfNeeded(transactionID: 21, productID: .boosterMoves, to: progress))
        XCTAssertTrue(store.applyIfNeeded(transactionID: 22, productID: .boosterBombs, to: progress))
        XCTAssertTrue(store.applyIfNeeded(transactionID: 23, productID: .boosterColor, to: progress))

        XCTAssertEqual(progress.boosterCount(.extraMoves), startMoves + IAPProductID.boosterPackCount)
        XCTAssertEqual(progress.boosterCount(.bombPack), startBombs + IAPProductID.boosterPackCount)
        XCTAssertEqual(progress.boosterCount(.colorBlast), startColor + IAPProductID.boosterPackCount)
    }

    func testApplyStarterPackOnce() {
        XCTAssertTrue(store.applyIfNeeded(transactionID: 31, productID: .starterPack, to: progress))
        XCTAssertGreaterThanOrEqual(progress.lives, LevelProgressStore.maxLives)
        XCTAssertTrue(progress.hasInfiniteLives)
        for kind in BoosterKind.allCases {
            XCTAssertGreaterThanOrEqual(progress.boosterCount(kind), IAPProductID.starterBoosterCount)
        }

        let livesAfterFirst = progress.lives
        XCTAssertFalse(store.applyIfNeeded(transactionID: 31, productID: .starterPack, to: progress))
        XCTAssertEqual(progress.lives, livesAfterFirst)
    }

    func testDifferentTransactionsGrantSeparately() {
        let start = progress.boosterCount(.bombPack)
        XCTAssertTrue(store.applyIfNeeded(transactionID: 41, productID: .boosterBombs, to: progress))
        XCTAssertTrue(store.applyIfNeeded(transactionID: 42, productID: .boosterBombs, to: progress))
        XCTAssertEqual(progress.boosterCount(.bombPack), start + IAPProductID.boosterPackCount * 2)
    }

    func testShopPriceLabelUsesStoreKitDisplayPrice() {
        XCTAssertEqual(ShopPurchasePrice.label(displayPrice: "€1,99"), "€1,99")
        XCTAssertEqual(ShopPurchasePrice.label(displayPrice: "$2.99"), "$2.99")
    }

    func testShopPriceLabelFallsBackToUnavailableCopy() {
        XCTAssertEqual(ShopPurchasePrice.label(displayPrice: nil), L10n.tr("shop.unavailable"))
        XCTAssertEqual(ShopPurchasePrice.label(displayPrice: "   "), L10n.tr("shop.unavailable"))
        XCTAssertNotEqual(ShopPurchasePrice.label(displayPrice: nil), "0.99")
        XCTAssertNotEqual(ShopPurchasePrice.label(displayPrice: nil), "2.99")
    }
}
