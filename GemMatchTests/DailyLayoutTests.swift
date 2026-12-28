import UIKit
import XCTest
@testable import GemMatch

@MainActor
final class DailyLayoutTests: XCTestCase {
    func testDailyScreenIconsAreBundledWithAlpha() {
        for name in StorybookIconAsset.dailyScreen {
            guard let image = UIImage(named: name), let cgImage = image.cgImage else {
                return XCTFail("Missing daily icon \(name)")
            }
            XCTAssertEqual(cgImage.width, 1024, name)
            XCTAssertEqual(cgImage.height, 1024, name)
            XCTAssertNotEqual(cgImage.alphaInfo, .none, name)
            XCTAssertNotEqual(cgImage.alphaInfo, .noneSkipLast, name)
            XCTAssertNotEqual(cgImage.alphaInfo, .noneSkipFirst, name)
        }
    }

    func testPoseFamiliesMatchTheDeclaredCanvases() {
        XCTAssertEqual(DailyLayout.family(for: CGSize(width: 402, height: 778)), .compactPortrait)
        XCTAssertEqual(DailyLayout.family(for: CGSize(width: 382, height: 644)), .compactPortrait)
        XCTAssertEqual(DailyLayout.family(for: CGSize(width: 669, height: 835)), .largePortrait)
        XCTAssertEqual(DailyLayout.family(for: CGSize(width: 834, height: 1194)), .largePortrait)
        XCTAssertEqual(DailyLayout.family(for: CGSize(width: 778, height: 402)), .compactLandscape)
        XCTAssertEqual(DailyLayout.family(for: CGSize(width: 874, height: 402)), .compactLandscape)
        XCTAssertEqual(DailyLayout.family(for: CGSize(width: 951, height: 553)), .largeLandscape)
        XCTAssertEqual(DailyLayout.family(for: CGSize(width: 1194, height: 834)), .largeLandscape)
    }

    func testDeclaredPoseMetricsKeepContentSizedAndReachable() {
        let poses: [(String, CGSize)] = [
            ("classicPortrait", CGSize(width: 402, height: 778)),
            ("duoClosed", CGSize(width: 382, height: 644)),
            ("duoOpenPortrait", CGSize(width: 669, height: 835)),
            ("iPadPortrait", CGSize(width: 834, height: 1194)),
            ("classicLandscape", CGSize(width: 778, height: 402)),
            ("duoOpenLandscape", CGSize(width: 951, height: 553)),
            ("iPadLandscape", CGSize(width: 1194, height: 834))
        ]

        for (name, canvas) in poses {
            let metrics = DailyLayout.metrics(for: canvas)
            XCTAssertEqual(metrics.family, DailyLayout.family(for: canvas), name)
            XCTAssertGreaterThanOrEqual(metrics.playButtonMinHeight, 44, name)
            XCTAssertGreaterThanOrEqual(metrics.collectionCellSide, 44, name)
            XCTAssertEqual(metrics.collectionColumns, 5, name)
            XCTAssertLessThanOrEqual(metrics.columnMaxWidth, canvas.width, name)
            XCTAssertGreaterThan(metrics.heroGem, 40, name)
            XCTAssertGreaterThan(metrics.headerTitleSize, 20, name)
            XCTAssertGreaterThanOrEqual(metrics.collectionPreviewGem, DailyLayout.collectionPreviewGemFloor, name)
            XCTAssertGreaterThanOrEqual(metrics.detailIcon, DailyLayout.detailIconFloor, name)
            XCTAssertGreaterThanOrEqual(metrics.playButtonIcon, DailyLayout.playButtonIconFloor, name)
            XCTAssertGreaterThanOrEqual(metrics.prizeSeal, DailyLayout.prizeSealFloor, name)
            XCTAssertGreaterThanOrEqual(metrics.prizeBookmark, DailyLayout.prizeBookmarkFloor, name)
            XCTAssertGreaterThanOrEqual(metrics.popupHero, DailyLayout.popupHeroFloor, name)
            XCTAssertLessThanOrEqual(metrics.popupMaxWidth, canvas.width, name)
            XCTAssertGreaterThan(metrics.popupMaxWidth, metrics.panelPaddingHorizontal * 2, name)
            XCTAssertGreaterThanOrEqual(metrics.panelPaddingHorizontal, DailyLayout.panelPaddingHorizontalFloor, name)
            XCTAssertGreaterThanOrEqual(metrics.panelPaddingVertical, DailyLayout.panelPaddingVerticalFloor, name)
            XCTAssertGreaterThanOrEqual(
                metrics.panelPaddingHorizontal,
                DailyLayout.panelOrnamentHorizontal + 28,
                name
            )
            XCTAssertGreaterThanOrEqual(
                metrics.panelPaddingVertical,
                DailyLayout.panelOrnamentVertical + 24,
                name
            )

            switch metrics.family {
            case .compactPortrait:
                XCTAssertFalse(metrics.usesTwoColumns, name)
                XCTAssertTrue(metrics.playButtonAnchored, name)
                XCTAssertTrue(metrics.compactChrome, name)
                XCTAssertEqual(metrics.columnMaxWidth, canvas.width - metrics.contentPadding * 2, accuracy: 0.5, name)
            case .largePortrait:
                XCTAssertFalse(metrics.usesTwoColumns, name)
                XCTAssertFalse(metrics.playButtonAnchored, name)
                XCTAssertTrue(metrics.fillsPortraitHeight, name)
                XCTAssertLessThanOrEqual(metrics.columnMaxWidth, DailyLayout.largePortraitColumnCap, name)
                XCTAssertLessThan(metrics.columnMaxWidth, canvas.width - 8, name)
                XCTAssertGreaterThan(metrics.collectionCellSide, 60, name)
                if canvas.width >= 800 {
                    XCTAssertGreaterThanOrEqual(metrics.columnMaxWidth, 700, name)
                    XCTAssertGreaterThanOrEqual(metrics.collectionCellSide, 110, name)
                    XCTAssertGreaterThanOrEqual(metrics.heroGem, 120, name)
                    XCTAssertGreaterThanOrEqual(metrics.collectionPreviewGem, 32, name)
                }
            case .compactLandscape:
                XCTAssertFalse(metrics.usesTwoColumns, name)
                XCTAssertTrue(metrics.playButtonAnchored, name)
                XCTAssertTrue(metrics.compactChrome, name)
                XCTAssertGreaterThanOrEqual(metrics.playButtonMinHeight, 44, name)
                XCTAssertGreaterThanOrEqual(metrics.scrollBottomInset, 12, name)
            case .largeLandscape:
                XCTAssertTrue(metrics.usesTwoColumns, name)
                XCTAssertFalse(metrics.playButtonAnchored, name)
                XCTAssertFalse(metrics.compactChrome, name)
            }
        }
    }

    func testDeclaredIconAndPanelFloorsStayReadable() {
        XCTAssertGreaterThanOrEqual(DailyLayout.detailIcon, 34)
        XCTAssertGreaterThanOrEqual(DailyLayout.playButtonIcon, 28)
        XCTAssertGreaterThanOrEqual(DailyLayout.prizeSeal, 26)
        XCTAssertGreaterThanOrEqual(DailyLayout.prizeBookmark, 24)
        XCTAssertGreaterThanOrEqual(DailyLayout.collectionPreviewGemFloor, 26)
        XCTAssertGreaterThanOrEqual(DailyLayout.panelPaddingHorizontalFloor, 28)
        XCTAssertGreaterThanOrEqual(DailyLayout.panelPaddingVerticalFloor, 24)
        XCTAssertEqual(DailyLayout.panelPaddingHorizontal(family: .compactPortrait), 44)
        XCTAssertEqual(DailyLayout.panelPaddingVertical(family: .compactPortrait), 40)
        XCTAssertEqual(DailyLayout.panelPaddingHorizontal(family: .largePortrait), 48)
        XCTAssertEqual(DailyLayout.panelPaddingVertical(family: .largePortrait), 44)
        XCTAssertEqual(DailyLayout.collectionPreviewGem(family: .compactPortrait), 26)
        XCTAssertEqual(DailyLayout.collectionPreviewGem(family: .compactLandscape), 26)
        XCTAssertGreaterThanOrEqual(DailyLayout.popupHeroFloor, 72)
        XCTAssertEqual(DailyLayout.popupHero(family: .compactPortrait), 80)
        XCTAssertEqual(DailyLayout.popupHero(family: .largePortrait), 96)
        XCTAssertEqual(DailyLayout.popupMaxWidthCap, 420)
    }

    func testCelebrationPopupKeepsDailyPanelPaddingOnDeclaredPoses() {
        let poses: [(String, CGSize)] = [
            ("classicPortrait", CGSize(width: 402, height: 778)),
            ("duoClosed", CGSize(width: 382, height: 644)),
            ("duoOpenPortrait", CGSize(width: 669, height: 835)),
            ("iPadPortrait", CGSize(width: 834, height: 1194)),
            ("classicLandscape", CGSize(width: 778, height: 402)),
            ("duoOpenLandscape", CGSize(width: 951, height: 553)),
            ("iPadLandscape", CGSize(width: 1194, height: 834))
        ]

        for (name, canvas) in poses {
            let metrics = DailyLayout.metrics(for: canvas)
            XCTAssertEqual(
                metrics.panelPaddingHorizontal,
                DailyLayout.panelPaddingHorizontal(family: metrics.family),
                name
            )
            XCTAssertEqual(
                metrics.panelPaddingVertical,
                DailyLayout.panelPaddingVertical(family: metrics.family),
                name
            )
            XCTAssertEqual(
                metrics.popupHero,
                DailyLayout.popupHero(family: metrics.family),
                name
            )
            XCTAssertEqual(
                metrics.popupMaxWidth,
                DailyLayout.popupMaxWidth(
                    family: metrics.family,
                    canvas: canvas,
                    padding: metrics.contentPadding
                ),
                name
            )
            let inner = metrics.popupMaxWidth - metrics.panelPaddingHorizontal * 2
            XCTAssertGreaterThan(inner, metrics.popupHero, name)
        }
    }

    func testCompactPortraitKeepsCollectionCellsReachableAfterPanelInsets() {
        for canvas in [CGSize(width: 402, height: 778), CGSize(width: 382, height: 644)] {
            let metrics = DailyLayout.metrics(for: canvas)
            XCTAssertGreaterThanOrEqual(metrics.collectionCellSide, 44)
            let previewRow = metrics.collectionPreviewGem * 5 + 6 * 4
            let panelInner = metrics.columnMaxWidth - metrics.panelPaddingHorizontal * 2
            XCTAssertLessThanOrEqual(previewRow, panelInner + 0.5)
        }
    }

    func testCollectionPrizeSlotsStayOnDaysThreeFiveSevenAndTen() {
        XCTAssertEqual(DailyLayout.prizeSlots, [3, 5, 7, 10])
        XCTAssertEqual(Array(LevelProgressStore.dailyStampMilestones.keys).sorted(), [3, 5, 7, 10])
        XCTAssertEqual(DailyLayout.collectionSlotCount, LevelProgressStore.dailyStampSlots)
        XCTAssertEqual(DailyStreakGem.allCases.count, 10)
    }

    func testDailyAndCollectionSourcesDeclareNoSystemSymbols() throws {
        let files = [
            "DailyChallengeView.swift",
            "DailyStampCardView.swift",
            "DailyLayout.swift"
        ]
        let root = URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent()
            .deletingLastPathComponent()
            .appendingPathComponent("GemMatch")

        for file in files {
            let source = try String(contentsOf: root.appendingPathComponent(file), encoding: .utf8)
            XCTAssertFalse(source.contains("systemName"), file)
            XCTAssertFalse(source.contains("checkmark.seal"), file)
            XCTAssertFalse(source.contains(".green"), file)
            XCTAssertFalse(source.contains("fill(.yellow)"), file)
            XCTAssertFalse(source.contains("Image(systemName"), file)
            XCTAssertFalse(source.contains(".alert("), file)
            XCTAssertFalse(source.contains("UIAlertController"), file)
            XCTAssertFalse(source.contains("Alert("), file)
        }
    }

    func testCelebrationPopupUsesStorybookChromeAndExistingCopy() throws {
        let root = URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent()
            .deletingLastPathComponent()
            .appendingPathComponent("GemMatch")
        let source = try String(
            contentsOf: root.appendingPathComponent("DailyStampCardView.swift"),
            encoding: .utf8
        )
        XCTAssertTrue(source.contains("DailyCelebrationPopup"))
        XCTAssertTrue(source.contains("StorybookPanel"))
        XCTAssertTrue(source.contains("StorybookPrimaryButton"))
        XCTAssertTrue(source.contains("DuoOverlayHost"))
        XCTAssertTrue(source.contains("StorybookIconAsset.sealCheck"))
        XCTAssertTrue(source.contains("metrics.panelInsets"))
        XCTAssertTrue(source.contains("daily.stamp.continue"))
        XCTAssertTrue(source.contains("daily.stamp.ok"))
        XCTAssertTrue(source.contains("daily.stamp.tomorrow_title"))
        XCTAssertTrue(source.contains("daily.stamp.tomorrow_body"))
        XCTAssertTrue(source.contains("daily.stamp.reward_title"))
        XCTAssertTrue(source.contains("daily.stamp.reward_body"))
        XCTAssertTrue(source.contains("daily.stamp.perfect_title"))
        XCTAssertTrue(source.contains("daily.stamp.perfect_body"))
        XCTAssertFalse(source.contains(".alert("))
    }

    func testDailyCopyStaysOnTheExistingLocalizedKeys() {
        let previous = L10n.languageCode
        defer { L10n.languageCode = previous }

        L10n.languageCode = "it"
        XCTAssertEqual(L10n.tr("daily.title"), "Daily")
        XCTAssertEqual(L10n.tr("daily.level.title"), "La prova di oggi")
        XCTAssertEqual(L10n.tr("daily.play"), "Gioca")
        XCTAssertEqual(L10n.tr("daily.replay"), "Rigioca")
        XCTAssertEqual(L10n.tr("daily.stamp.title"), "Collezione gemme")
        XCTAssertEqual(L10n.tr("daily.details_section"), "La prova di oggi")
        XCTAssertEqual(L10n.tr("daily.stamp.reward_title"), "Premio sbloccato!")
        XCTAssertEqual(L10n.tr("daily.stamp.perfect_title"), "Settimana di cristallo!")
        XCTAssertEqual(L10n.tr("daily.stamp.tomorrow_title"), "A domani")
        XCTAssertEqual(L10n.tr("daily.stamp.continue"), "Continua")
        XCTAssertEqual(L10n.tr("daily.stamp.ok"), "Ok")

        L10n.languageCode = "en"
        XCTAssertEqual(L10n.tr("daily.title"), "Daily")
        XCTAssertEqual(L10n.tr("daily.level.title"), "Today’s challenge")
        XCTAssertEqual(L10n.tr("daily.play"), "Play")
        XCTAssertEqual(L10n.tr("daily.replay"), "Play again")
        XCTAssertEqual(L10n.tr("daily.stamp.title"), "Gem collection")
        XCTAssertEqual(L10n.tr("daily.stamp.reward_title"), "Reward unlocked!")
        XCTAssertEqual(L10n.tr("daily.stamp.perfect_title"), "Crystal week!")
        XCTAssertEqual(L10n.tr("daily.stamp.tomorrow_title"), "See you tomorrow")
        XCTAssertEqual(L10n.tr("daily.stamp.continue"), "Continue")
        XCTAssertEqual(L10n.tr("daily.stamp.ok"), "OK")
    }
}
