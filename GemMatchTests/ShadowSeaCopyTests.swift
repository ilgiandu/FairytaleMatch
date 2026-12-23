import XCTest
@testable import GemMatch

@MainActor
final class ShadowSeaCopyTests: XCTestCase {
    private var previousLanguageCode: String!

    override func setUp() async throws {
        try await super.setUp()
        previousLanguageCode = L10n.languageCode
    }

    override func tearDown() async throws {
        L10n.languageCode = previousLanguageCode
        try await super.tearDown()
    }

    func testLockedCardCopyExplainsFirstStoryUnlockInItalianAndEnglish() {
        L10n.languageCode = "it"
        XCTAssertEqual(
            L10n.tr("adventure.shadow.coming"),
            "Si sblocca completando la prima storia: Il Cristallo Primordiale."
        )
        XCTAssertFalse(L10n.tr("adventure.shadow.coming").localizedCaseInsensitiveContains("ortografia"))

        L10n.languageCode = "en"
        XCTAssertEqual(
            L10n.tr("adventure.shadow.coming"),
            "Unlocks by completing the first story: The Primordial Crystal."
        )
        XCTAssertFalse(L10n.tr("adventure.shadow.coming").localizedCaseInsensitiveContains("spelling"))
    }

    func testComingSoonStubsKeepPlaceholderCopy() {
        L10n.languageCode = "it"
        XCTAssertEqual(L10n.tr("adventure.coming.badge"), "Prossimamente")
        XCTAssertTrue(AdventureCatalog.adventure(id: AdventureID.emberPeaks)?.isFutureStub == true)
        XCTAssertTrue(AdventureCatalog.adventure(id: AdventureID.jadeGrove)?.isFutureStub == true)
        XCTAssertFalse(AdventureCatalog.adventure(id: AdventureID.shadowSea)?.isFutureStub == true)
    }
}
