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

    func testDuoOpenLandscapeInsetsTheSplitBoardOffTheDisplayCorner() {
        let canvas = CGSize(width: 867, height: 635)
        XCTAssertTrue(PlayHUDLayout.isDuoOpenLandscapeCanvas(canvas))
        let insets = PlayHUDLayout.splitBoardInsets(canvas: canvas, safeLeading: 0, safeTop: 0)
        XCTAssertEqual(insets.leading, 18, accuracy: 0.01)
        XCTAssertEqual(insets.top, 18, accuracy: 0.01)
        XCTAssertEqual(insets.trailing, 6, accuracy: 0.01)
        XCTAssertEqual(insets.bottom, 6, accuracy: 0.01)
        XCTAssertEqual(PlayHUDLayout.splitBoardSide(slot: 507, insets: insets), 483, accuracy: 0.01)

        let oppositeRail = PlayHUDLayout.splitBoardInsets(canvas: canvas, safeLeading: 84, safeTop: 0)
        XCTAssertEqual(oppositeRail.leading, 6, accuracy: 0.01)
        XCTAssertEqual(oppositeRail.top, 18, accuracy: 0.01)

        let iPad = PlayHUDLayout.splitBoardInsets(
            canvas: CGSize(width: 1376, height: 980),
            safeLeading: 0,
            safeTop: 32
        )
        XCTAssertEqual(iPad.leading, 6, accuracy: 0.01)
        XCTAssertEqual(iPad.top, 6, accuracy: 0.01)
        XCTAssertFalse(PlayHUDLayout.isDuoOpenLandscapeCanvas(CGSize(width: 1376, height: 980)))
        XCTAssertFalse(PlayHUDLayout.isDuoOpenLandscapeCanvas(CGSize(width: 750, height: 382)))
        XCTAssertFalse(PlayHUDLayout.isDuoOpenLandscapeCanvas(CGSize(width: 669, height: 835)))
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

    func testPaintedWellsMatchMeasuredArtworkFrames() {
        assertWells(
            HUDScoreCardWells.medallions,
            ribbon: CGRect(x: 0.3530, y: 0.0386, width: 0.2967, height: 0.1530),
            objective: CGRect(x: 0.2437, y: 0.2813, width: 0.5153, height: 0.6662),
            moves: CGRect(x: 0.0256, y: 0.3029, width: 0.1651, height: 0.5533),
            points: CGRect(x: 0.8112, y: 0.3029, width: 0.1633, height: 0.5533)
        )
        assertWells(
            HUDScoreCardWells.banner,
            ribbon: CGRect(x: 0.3290, y: 0.0291, width: 0.3420, height: 0.1696),
            objective: CGRect(x: 0.0893, y: 0.3263, width: 0.3596, height: 0.5541),
            moves: CGRect(x: 0.4779, y: 0.3150, width: 0.1976, height: 0.5784),
            points: CGRect(x: 0.7016, y: 0.3376, width: 0.2086, height: 0.5654)
        )
        assertWells(
            HUDScoreCardWells.stacked,
            ribbon: CGRect(x: 0.2009, y: 0.0106, width: 0.5961, height: 0.0534),
            objective: CGRect(x: 0.1004, y: 0.0890, width: 0.7959, height: 0.5504),
            moves: CGRect(x: 0.0659, y: 0.6822, width: 0.4006, height: 0.1964),
            points: CGRect(x: 0.5346, y: 0.6822, width: 0.3844, height: 0.1987)
        )
    }

    func testWellCentersAreThePaintedWellCenters() {
        for style in [HUDScoreCardStyle.medallions, .banner, .stacked] {
            let wells = HUDScoreCardWells.layout(for: style)
            for rect in [wells.ribbon, wells.objective, wells.moves, wells.points] {
                XCTAssertEqual(rect.midX, rect.minX + rect.width / 2, accuracy: 0.0001, style.assetName)
                XCTAssertEqual(rect.midY, rect.minY + rect.height / 2, accuracy: 0.0001, style.assetName)
            }
        }
        XCTAssertEqual(HUDScoreCardWells.medallions.objective.midX, 0.50135, accuracy: 0.001)
        XCTAssertEqual(HUDScoreCardWells.banner.ribbon.midX, 0.5000, accuracy: 0.002)
        XCTAssertEqual(HUDScoreCardWells.stacked.objective.midX, 0.49835, accuracy: 0.002)
    }

    func testPortraitMedallionWellsMatchThePaintedCircles() {
        let wells = HUDScoreCardWells.medallions
        XCTAssertEqual(wells.moves.midX, 0.10815, accuracy: 0.002)
        XCTAssertEqual(wells.points.midX, 0.89285, accuracy: 0.002)
        XCTAssertEqual(wells.moves.midY, wells.points.midY, accuracy: 0.002)
        let card = PlayHUDLayout.portraitCardSize(
            canvas: CGSize(width: 402, height: 778),
            compact: false,
            headerHeight: 52,
            boosterHeight: 92
        )
        let wellSide = min(card.width * wells.moves.width, card.height * wells.moves.height)
        XCTAssertGreaterThan(wellSide, 54)
        XCTAssertTrue(
            PlayHUDLayout.metricShowsIcon(
                wellSize: CGSize(width: wellSide, height: wellSide),
                circular: true
            )
        )
        XCTAssertFalse(
            PlayHUDLayout.metricShowsIcon(
                wellSize: CGSize(width: 40, height: 40),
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

    func testSevenPosesKeepBoardAndCardSizesIndependentOfCombo() {
        let poses: [(String, CGSize, Bool, CGFloat, CGFloat)] = [
            ("classicPortrait", CGSize(width: 402, height: 778), false, 52, 92),
            ("duoClosedPortrait", CGSize(width: 382, height: 644), true, 48, 78),
            ("duoOpenPortrait", CGSize(width: 669, height: 835), false, 52, 92),
            ("iPadPortrait", CGSize(width: 834, height: 1194), false, 52, 92),
            ("classicLandscape", CGSize(width: 778, height: 381), false, 92, 78),
            ("duoOpenLandscape", CGSize(width: 951, height: 553), false, 92, 78),
            ("iPadLandscape", CGSize(width: 1194, height: 834), false, 92, 78)
        ]
        for (name, canvas, compact, header, boosters) in poses {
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
        }
        XCTAssertEqual(PlayHUDLayout.landscapeBoardSide(canvas: CGSize(width: 778, height: 381)), 365, accuracy: 0.5)
        XCTAssertEqual(PlayHUDLayout.landscapeBoardSide(canvas: CGSize(width: 951, height: 553)), 537, accuracy: 0.5)
        XCTAssertEqual(PlayHUDLayout.landscapeBoardSide(canvas: CGSize(width: 1194, height: 834)), 786, accuracy: 0.5)
    }

    private func assertWells(
        _ layout: HUDScoreCardWells.Layout,
        ribbon: CGRect,
        objective: CGRect,
        moves: CGRect,
        points: CGRect
    ) {
        XCTAssertEqual(layout.ribbon, ribbon)
        XCTAssertEqual(layout.objective, objective)
        XCTAssertEqual(layout.moves, moves)
        XCTAssertEqual(layout.points, points)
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
