import UIKit
import XCTest
@testable import GemMatch

@MainActor
final class HUDScoreCardTests: XCTestCase {
    func testHUDCardAndIconAssetsAreBundledWithAlpha() {
        assertAsset(HUDScoreCardAsset.cardA, width: 1994, height: 619)
        assertAsset(HUDScoreCardAsset.cardC, width: 2150, height: 647)
        assertAsset(HUDScoreCardAsset.cardB, width: 926, height: 1797)
        for name in HUDScoreCardAsset.allIcons {
            assertAsset(name, width: 1024, height: 1024)
        }
    }

    func testScoreCardStyleFollowsTheSpaceFamily() {
        XCTAssertEqual(PlayHUDLayout.style(forCanvas: CGSize(width: 402, height: 778)), .medallions)
        XCTAssertEqual(PlayHUDLayout.style(forCanvas: CGSize(width: 382, height: 644)), .medallions)
        XCTAssertEqual(PlayHUDLayout.style(forCanvas: CGSize(width: 669, height: 835)), .medallions)
        XCTAssertEqual(PlayHUDLayout.style(forCanvas: CGSize(width: 834, height: 1194)), .medallions)
        XCTAssertEqual(PlayHUDLayout.style(forCanvas: CGSize(width: 778, height: 381)), .banner)
        XCTAssertEqual(PlayHUDLayout.style(forCanvas: CGSize(width: 778, height: 402)), .banner)
        XCTAssertEqual(PlayHUDLayout.style(forCanvas: CGSize(width: 951, height: 553)), .stacked)
        XCTAssertEqual(PlayHUDLayout.style(forCanvas: CGSize(width: 1194, height: 834)), .stacked)
    }

    func testPortraitCardKeepsSourceAspectAndGrowsWithTheBoardOnWideCanvases() {
        let classic = PlayHUDLayout.portraitCardSize(
            canvas: CGSize(width: 402, height: 778),
            compact: false,
            headerHeight: 52,
            boosterHeight: 92
        )
        XCTAssertEqual(classic.width, 382, accuracy: 0.5)
        XCTAssertEqual(
            classic.width / classic.height,
            HUDScoreCardStyle.medallions.aspectRatio,
            accuracy: 0.01
        )

        let duoClosed = PlayHUDLayout.portraitCardSize(
            canvas: CGSize(width: 382, height: 644),
            compact: true,
            headerHeight: 48,
            boosterHeight: 78
        )
        XCTAssertEqual(duoClosed.width, 362, accuracy: 0.5)
        XCTAssertGreaterThan(duoClosed.height, 100)
        let medallion = min(
            duoClosed.width * HUDScoreCardWells.medallions.moves.width,
            duoClosed.height * HUDScoreCardWells.medallions.moves.height
        )
        XCTAssertGreaterThan(medallion, 46)
        XCTAssertTrue(
            PlayHUDLayout.metricShowsIcon(
                wellSize: CGSize(width: medallion, height: medallion),
                circular: true
            )
        )

        let duoOpenCanvas = CGSize(width: 669, height: 835)
        let duoOpen = PlayHUDLayout.portraitCardSize(
            canvas: duoOpenCanvas,
            compact: false,
            headerHeight: 52,
            boosterHeight: 92
        )
        let duoOpenBoard = PlayHUDLayout.portraitBoardSide(
            canvas: duoOpenCanvas,
            compact: false,
            headerHeight: 52,
            boosterHeight: 92
        )
        XCTAssertGreaterThan(duoOpen.height, 136)
        XCTAssertGreaterThan(duoOpen.width, 480)
        XCTAssertEqual(duoOpen.width, duoOpenBoard, accuracy: 2)
        XCTAssertEqual(
            duoOpen.width / duoOpen.height,
            HUDScoreCardStyle.medallions.aspectRatio,
            accuracy: 0.01
        )

        let iPadCanvas = CGSize(width: 834, height: 1194)
        let iPad = PlayHUDLayout.portraitCardSize(
            canvas: iPadCanvas,
            compact: false,
            headerHeight: 52,
            boosterHeight: 92
        )
        let iPadBoard = PlayHUDLayout.portraitBoardSide(
            canvas: iPadCanvas,
            compact: false,
            headerHeight: 52,
            boosterHeight: 92
        )
        XCTAssertGreaterThan(iPad.width, 700)
        XCTAssertGreaterThan(iPad.height, 200)
        XCTAssertEqual(iPad.width, iPadBoard, accuracy: 2)
    }

    func testFiveDigitPointsScaleTheNumberRatherThanTheCard() {
        let four = PlayHUDLayout.medallionValuePointSize(cardWidth: 362, digits: 4, dynamicType: 1)
        let five = PlayHUDLayout.medallionValuePointSize(cardWidth: 362, digits: 5, dynamicType: 1)
        XCTAssertLessThan(five, four)
        let card = PlayHUDLayout.portraitCardSize(
            canvas: CGSize(width: 382, height: 644),
            compact: true,
            headerHeight: 48,
            boosterHeight: 78
        )
        XCTAssertEqual(card.width, 362, accuracy: 0.5)
    }

    func testComboMessageDoesNotChangeBoardSideOnAnyFormFactor() {
        let cases: [(String, CGSize, Bool, CGFloat, CGFloat)] = [
            ("classicPortrait", CGSize(width: 402, height: 778), false, 52, 92),
            ("classicCompact", CGSize(width: 375, height: 667), true, 48, 78),
            ("duoClosedPortrait", CGSize(width: 382, height: 644), true, 48, 78),
            ("duoOpenPortrait", CGSize(width: 669, height: 835), false, 52, 92),
            ("iPadPortrait", CGSize(width: 834, height: 1194), false, 52, 92),
            ("classicLandscape", CGSize(width: 778, height: 381), false, 92, 78),
            ("duoOpenLandscape", CGSize(width: 951, height: 553), false, 92, 78),
            ("iPadLandscape", CGSize(width: 1194, height: 834), false, 92, 78)
        ]

        for (name, canvas, compact, header, boosters) in cases {
            let hidden = PlayHUDLayout.boardSide(
                canvas: canvas,
                compact: compact,
                headerHeight: header,
                boosterHeight: boosters,
                comboVisible: false
            )
            let visible = PlayHUDLayout.boardSide(
                canvas: canvas,
                compact: compact,
                headerHeight: header,
                boosterHeight: boosters,
                comboVisible: true
            )
            XCTAssertEqual(hidden, visible, accuracy: 0.01, name)
            XCTAssertGreaterThan(hidden, 120, name)
        }
    }

    func testClassicLandscapeUsesTheWideBannerWithoutShrinkingTheBoard() {
        let canvas = CGSize(width: 778, height: 381)
        XCTAssertTrue(PlayHUDLayout.usesCompactLandscapeChrome(forCanvas: canvas))
        XCTAssertEqual(PlayHUDLayout.style(forCanvas: canvas), .banner)
        let chrome = PlayHUDLayout.landscapeChromeWidth(canvas: canvas)
        let card = PlayHUDLayout.landscapeCardSize(canvas: canvas)
        XCTAssertGreaterThan(card.width, 300)
        XCTAssertGreaterThan(card.height, 90)
        XCTAssertLessThanOrEqual(card.width, chrome - 16 + 0.5)
        XCTAssertEqual(
            card.width / card.height,
            HUDScoreCardStyle.banner.aspectRatio,
            accuracy: 0.02
        )
        XCTAssertEqual(
            PlayHUDLayout.landscapeBoardSide(canvas: canvas),
            max(120, min(canvas.height - 16, canvas.width - chrome - 28)),
            accuracy: 0.01
        )
        XCTAssertEqual(PlayHUDLayout.landscapeBoardSide(canvas: canvas), 365, accuracy: 0.5)
    }

    func testDuoOpenLandscapeKeepsTheExistingStackedCardSize() {
        let canvas = CGSize(width: 951, height: 553)
        XCTAssertFalse(PlayHUDLayout.usesCompactLandscapeChrome(forCanvas: canvas))
        XCTAssertEqual(PlayHUDLayout.style(forCanvas: canvas), .stacked)
        let card = PlayHUDLayout.landscapeCardSize(canvas: canvas)
        XCTAssertEqual(card.width, 172.6, accuracy: 1.5)
        XCTAssertEqual(card.height, 335.0, accuracy: 2.0)
        XCTAssertEqual(PlayHUDLayout.landscapeBoardSide(canvas: canvas), 537, accuracy: 0.5)
        XCTAssertEqual(
            PlayHUDLayout.landscapeChromeWidth(canvas: canvas),
            PlayHUDLayout.landscapeChromeWidth(canvasWidth: canvas.width),
            accuracy: 0.01
        )
    }

    func testIPadLandscapeKeepsTheStackedCard() {
        let canvas = CGSize(width: 1194, height: 834)
        XCTAssertFalse(PlayHUDLayout.usesCompactLandscapeChrome(forCanvas: canvas))
        XCTAssertEqual(PlayHUDLayout.style(forCanvas: canvas), .stacked)
        let card = PlayHUDLayout.landscapeCardSize(canvas: canvas)
        XCTAssertEqual(
            card.width / card.height,
            HUDScoreCardStyle.stacked.aspectRatio,
            accuracy: 0.02
        )
        XCTAssertEqual(PlayHUDLayout.landscapeBoardSide(canvas: canvas), 786, accuracy: 0.5)
    }

    func testPortraitMedallionWellsStayInsideTheSafeCircleAndAboveTheWaves() {
        let wells = HUDScoreCardWells.medallions
        XCTAssertLessThan(wells.moves.maxY, 0.81)
        XCTAssertLessThan(wells.points.maxY, 0.81)
        XCTAssertGreaterThan(wells.moves.minY, 0.32)
        XCTAssertLessThan(wells.objective.maxY, 0.71)
        XCTAssertGreaterThan(wells.objective.minY, 0.23)
        let card = PlayHUDLayout.portraitCardSize(
            canvas: CGSize(width: 402, height: 778),
            compact: false,
            headerHeight: 52,
            boosterHeight: 92
        )
        let wellSide = min(card.width * wells.moves.width, card.height * wells.moves.height)
        XCTAssertGreaterThan(wellSide, 46)
        XCTAssertTrue(
            PlayHUDLayout.metricShowsIcon(
                wellSize: CGSize(width: wellSide, height: wellSide),
                circular: true
            )
        )
    }

    func testWellsStayInsideTheCardAndKeepTheSameHierarchy() {
        for style in [HUDScoreCardStyle.medallions, .banner, .stacked] {
            let wells = HUDScoreCardWells.layout(for: style)
            for rect in [wells.ribbon, wells.objective, wells.moves, wells.points] {
                XCTAssertGreaterThanOrEqual(rect.minX, 0, style.assetName)
                XCTAssertGreaterThanOrEqual(rect.minY, 0, style.assetName)
                XCTAssertLessThanOrEqual(rect.maxX, 1.001, style.assetName)
                XCTAssertLessThanOrEqual(rect.maxY, 1.001, style.assetName)
            }
            XCTAssertLessThan(wells.ribbon.maxY, wells.objective.minY + 0.08, style.assetName)
            XCTAssertLessThan(wells.moves.minX, wells.points.minX, style.assetName)
        }
        XCTAssertLessThan(
            HUDScoreCardWells.medallions.moves.maxX,
            HUDScoreCardWells.medallions.objective.minX + 0.02
        )
        XCTAssertLessThan(
            HUDScoreCardWells.banner.objective.maxX,
            HUDScoreCardWells.banner.moves.minX + 0.02
        )
        XCTAssertGreaterThan(
            HUDScoreCardWells.stacked.moves.minY,
            HUDScoreCardWells.stacked.objective.maxY - 0.02
        )
    }

    private func assertAsset(_ name: String, width: Int, height: Int) {
        guard let image = UIImage(named: name), let cgImage = image.cgImage else {
            return XCTFail("Missing asset \(name)")
        }
        XCTAssertEqual(cgImage.width, width, name)
        XCTAssertEqual(cgImage.height, height, name)
        XCTAssertNotEqual(cgImage.alphaInfo, .none, name)
        XCTAssertNotEqual(cgImage.alphaInfo, .noneSkipLast, name)
        XCTAssertNotEqual(cgImage.alphaInfo, .noneSkipFirst, name)
    }
}
