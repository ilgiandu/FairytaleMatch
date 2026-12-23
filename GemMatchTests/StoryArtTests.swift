import UIKit
import XCTest
@testable import GemMatch

@MainActor
final class StoryArtTests: XCTestCase {
    func testSingleColumnLayoutKeepsOriginalChapterPlates() {
        for adventureID in [AdventureID.primordial, AdventureID.shadowSea] {
            for chapter in LevelCatalog.chapters(for: adventureID) {
                XCTAssertEqual(
                    StoryArt.illustration(for: chapter, mode: .intro, twoColumn: false),
                    expectedName(adventureID: adventureID, chapterID: chapter.id, mode: .intro, twoColumn: false)
                )
                XCTAssertEqual(
                    StoryArt.illustration(for: chapter, mode: .outro, twoColumn: false),
                    expectedName(adventureID: adventureID, chapterID: chapter.id, mode: .outro, twoColumn: false)
                )
            }
        }
    }

    func testTwoColumnLayoutUsesVerticalChapterPlates() {
        for adventureID in [AdventureID.primordial, AdventureID.shadowSea] {
            for chapter in LevelCatalog.chapters(for: adventureID) {
                XCTAssertEqual(
                    StoryArt.illustration(for: chapter, mode: .intro, twoColumn: true),
                    expectedName(adventureID: adventureID, chapterID: chapter.id, mode: .intro, twoColumn: true)
                )
                XCTAssertEqual(
                    StoryArt.illustration(for: chapter, mode: .outro, twoColumn: true),
                    expectedName(adventureID: adventureID, chapterID: chapter.id, mode: .outro, twoColumn: true)
                )
            }
        }
    }

    func testOriginalAndVerticalChapterPlatesAreBundled() {
        for adventureID in [AdventureID.primordial, AdventureID.shadowSea] {
            for chapter in LevelCatalog.chapters(for: adventureID) {
                for mode in [ChapterStoryMode.intro, .outro] {
                    for twoColumn in [false, true] {
                        let name = StoryArt.illustration(for: chapter, mode: mode, twoColumn: twoColumn)
                        XCTAssertNotNil(name)
                        XCTAssertNotNil(
                            UIImage(named: name ?? ""),
                            "Missing story plate \(name ?? "nil")"
                        )
                    }
                }
            }
        }
    }

    func testTwoColumnPlateFadeBlendsEdgesWithoutEatingTheSubject() {
        let duoPane = CGSize(width: 390, height: 720)
        let fade = DissolvedStoryPlate.edgeFade(for: duoPane)
        XCTAssertGreaterThanOrEqual(fade, 32)
        XCTAssertLessThanOrEqual(fade, duoPane.width * 0.22)
        XCTAssertLessThan(fade * 2, duoPane.width * 0.5)

        let landscapeColumn = CGSize(width: 280, height: 360)
        let landscapeFade = DissolvedStoryPlate.edgeFade(for: landscapeColumn)
        XCTAssertGreaterThanOrEqual(landscapeFade, 32)
        XCTAssertLessThan(landscapeFade * 2, min(landscapeColumn.width, landscapeColumn.height) * 0.5)
    }

    func testTwoColumnLayoutFollowsSideBySidePanes() {
        let landscape = DuoCanvas(size: CGSize(width: 900, height: 600), fold: nil)
        XCTAssertTrue(landscape.usesSplitHub)
        XCTAssertTrue(landscape.usesTwoColumnLayout)

        let portrait = DuoCanvas(size: CGSize(width: 390, height: 844), fold: nil)
        XCTAssertFalse(portrait.usesSplitHub)
        XCTAssertFalse(portrait.usesTwoColumnLayout)

        let verticalFold = DuoFoldPanes(
            axis: .vertical,
            first: CGRect(x: 0, y: 0, width: 400, height: 800),
            second: CGRect(x: 430, y: 0, width: 400, height: 800),
            band: CGRect(x: 400, y: 0, width: 30, height: 800)
        )
        XCTAssertTrue(DuoCanvas(size: CGSize(width: 830, height: 800), fold: verticalFold).usesTwoColumnLayout)

        let horizontalFold = DuoFoldPanes(
            axis: .horizontal,
            first: CGRect(x: 0, y: 0, width: 800, height: 400),
            second: CGRect(x: 0, y: 430, width: 800, height: 400),
            band: CGRect(x: 0, y: 400, width: 800, height: 30)
        )
        XCTAssertFalse(DuoCanvas(size: CGSize(width: 800, height: 830), fold: horizontalFold).usesTwoColumnLayout)
    }

    private func expectedName(
        adventureID: String,
        chapterID: Int,
        mode: ChapterStoryMode,
        twoColumn: Bool
    ) -> String {
        let prefix = adventureID == AdventureID.shadowSea ? "StoryShadowSea" : "StoryPrimordial"
        let beat = mode == .intro ? "Intro" : "Outro"
        let base = "\(prefix)Ch\(chapterID)\(beat)"
        return twoColumn ? "\(base)Verticale" : base
    }
}
