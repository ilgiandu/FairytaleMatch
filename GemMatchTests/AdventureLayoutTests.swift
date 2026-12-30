import UIKit
import XCTest
@testable import GemMatch

@MainActor
final class AdventureLayoutTests: XCTestCase {
    func testAdventureScreenIconsAreBundledWithAlpha() {
        for name in AdventureIconAsset.screen {
            guard let image = UIImage(named: name), let cgImage = image.cgImage else {
                return XCTFail("Missing adventures icon \(name)")
            }
            XCTAssertEqual(cgImage.width, 1024, name)
            XCTAssertEqual(cgImage.height, 1024, name)
            if name == AdventureIconAsset.flame || name == AdventureIconAsset.leaf {
                continue
            }
            XCTAssertNotEqual(cgImage.alphaInfo, .none, name)
            XCTAssertNotEqual(cgImage.alphaInfo, .noneSkipLast, name)
            XCTAssertNotEqual(cgImage.alphaInfo, .noneSkipFirst, name)
        }
    }

    func testPoseFamiliesMatchTheDeclaredCanvases() {
        XCTAssertEqual(AdventureLayout.family(for: CGSize(width: 402, height: 778)), .compactPortrait)
        XCTAssertEqual(AdventureLayout.family(for: CGSize(width: 382, height: 644)), .compactPortrait)
        XCTAssertEqual(AdventureLayout.family(for: CGSize(width: 669, height: 835)), .largePortrait)
        XCTAssertEqual(AdventureLayout.family(for: CGSize(width: 834, height: 1194)), .largePortrait)
        XCTAssertEqual(AdventureLayout.family(for: CGSize(width: 778, height: 402)), .compactLandscape)
        XCTAssertEqual(AdventureLayout.family(for: CGSize(width: 874, height: 402)), .compactLandscape)
        XCTAssertEqual(AdventureLayout.family(for: CGSize(width: 951, height: 553)), .largeLandscape)
        XCTAssertEqual(AdventureLayout.family(for: CGSize(width: 1194, height: 834)), .largeLandscape)
    }

    func testDeclaredPosesKeepTheRequestedColumnFamilies() {
        let poses: [(String, CGSize, AdventurePlacement)] = [
            ("classicPortrait", CGSize(width: 402, height: 778), .singleColumn),
            ("duoClosed", CGSize(width: 382, height: 644), .singleColumn),
            ("duoOpenPortrait", CGSize(width: 669, height: 835), .centeredColumn),
            ("iPadPortrait", CGSize(width: 834, height: 1194), .centeredColumn),
            ("classicLandscape", CGSize(width: 778, height: 402), .singleColumn),
            ("duoOpenLandscape", CGSize(width: 951, height: 553), .twoColumnCards),
            ("iPadLandscape", CGSize(width: 1194, height: 834), .twoColumnCards)
        ]

        for (name, canvas, placement) in poses {
            let metrics = AdventureLayout.metrics(for: canvas)
            XCTAssertEqual(
                AdventureLayout.placement(for: canvas, verticalHinge: false, horizontalHinge: false),
                placement,
                name
            )
            XCTAssertEqual(
                AdventureLayout.placement(for: canvas, verticalHinge: true, horizontalHinge: false),
                .hingePanes,
                name
            )
            XCTAssertEqual(
                AdventureLayout.placement(for: canvas, verticalHinge: false, horizontalHinge: true),
                .hingePanes,
                name
            )
            XCTAssertGreaterThanOrEqual(metrics.cardPaddingHorizontal, 16, name)
            XCTAssertGreaterThanOrEqual(metrics.cardPaddingVertical, 12, name)
            XCTAssertGreaterThanOrEqual(metrics.portraitSide, 72, name)

            switch metrics.family {
            case .compactPortrait, .compactLandscape:
                XCTAssertFalse(metrics.usesTwoColumns, name)
                XCTAssertEqual(
                    metrics.columnMaxWidth,
                    canvas.width - metrics.contentPaddingLeading - metrics.contentPaddingTrailing,
                    accuracy: 0.5,
                    name
                )
            case .largePortrait:
                XCTAssertFalse(metrics.usesTwoColumns, name)
                XCTAssertLessThanOrEqual(metrics.columnMaxWidth, AdventureLayout.largePortraitColumnCap, name)
                XCTAssertLessThanOrEqual(
                    metrics.columnMaxWidth,
                    canvas.width - metrics.contentPaddingLeading - metrics.contentPaddingTrailing + 0.5,
                    name
                )
                if canvas.width >= 800 {
                    XCTAssertLessThan(
                        metrics.columnMaxWidth + metrics.contentPaddingLeading + metrics.contentPaddingTrailing,
                        canvas.width,
                        name
                    )
                }
            case .largeLandscape:
                XCTAssertTrue(metrics.usesTwoColumns, name)
                XCTAssertEqual(
                    metrics.columnMaxWidth,
                    canvas.width - metrics.contentPaddingLeading - metrics.contentPaddingTrailing,
                    accuracy: 0.5,
                    name
                )
                let cardWidth = (metrics.columnMaxWidth - metrics.columnGap) / 2
                XCTAssertGreaterThan(cardWidth - metrics.cardPaddingHorizontal * 2, 160, name)
            }

            if canvas.width >= 700 {
                XCTAssertGreaterThanOrEqual(
                    metrics.contentPaddingTrailing,
                    AdventureLayout.duoSideMenuTrailing,
                    name
                )
            }
        }
    }

    func testAdventureSourcesDeclareNoSystemSymbolsAndKeepExistingCopy() throws {
        let files = ["AdventureMapView.swift", "AdventureLayout.swift"]
        let root = URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent()
            .deletingLastPathComponent()
            .appendingPathComponent("GemMatch")

        for file in files {
            let source = try String(contentsOf: root.appendingPathComponent(file), encoding: .utf8)
            XCTAssertFalse(source.contains("systemName"), file)
            XCTAssertFalse(source.contains("Image(systemName"), file)
            XCTAssertFalse(source.contains(".orange"), file)
            XCTAssertFalse(source.contains("Color.orange"), file)
            XCTAssertFalse(source.contains("lineLimit"), file)
            XCTAssertFalse(source.contains("minimumScaleFactor"), file)
        }

        let view = try String(contentsOf: root.appendingPathComponent("AdventureMapView.swift"), encoding: .utf8)
        XCTAssertTrue(view.contains("AdventureIconAsset.flame"))
        XCTAssertTrue(view.contains("AdventureIconAsset.leaf"))
        XCTAssertTrue(view.contains("AdventureIconAsset.lock"))
        XCTAssertTrue(view.contains("StorybookIconAsset.chevron"))
        XCTAssertTrue(view.contains("StorybookIconAsset.stars"))
        XCTAssertTrue(view.contains("AdventureSparkleMark"))
        XCTAssertTrue(view.contains("AdventureTile") || view.contains("tileBackdrop"))
        XCTAssertTrue(view.contains("LiraFace"))
        XCTAssertTrue(view.contains("GianduFace"))
        XCTAssertTrue(view.contains("LibraryBookPrimordial"))
        XCTAssertTrue(view.contains("fixedSize(horizontal: false, vertical: true)"))
        XCTAssertTrue(view.contains("foldBody(fold:"))
        XCTAssertTrue(view.contains("isAdventurePlayable"))
        XCTAssertTrue(view.contains("LivesBadge"))
        XCTAssertTrue(view.contains("onOpenLibrary"))
        XCTAssertTrue(view.contains("onOpenAdventure"))
        XCTAssertTrue(view.contains("design: .serif"))
        XCTAssertTrue(view.contains("AdventureChrome.ivory"))
        XCTAssertTrue(view.contains("AdventureChrome.gold"))
        XCTAssertTrue(view.contains("AdventureChrome.night"))
        XCTAssertFalse(view.contains("chevron.left"))
        XCTAssertFalse(view.contains("chevron.right"))
        XCTAssertFalse(view.contains("lock.fill"))
        XCTAssertFalse(view.contains("flame.fill"))
        XCTAssertFalse(view.contains("leaf.fill"))
        XCTAssertFalse(view.contains("sparkle"))
    }

    func testAdventureCopyStaysOnTheExistingLocalizedKeys() {
        let previous = L10n.languageCode
        defer { L10n.languageCode = previous }

        L10n.languageCode = "it"
        XCTAssertEqual(L10n.tr("adventures.title"), "Avventure")
        XCTAssertEqual(L10n.tr("adventures.subtitle"), "Scegli una storia e vivi la campagna")
        XCTAssertEqual(L10n.tr("library.title"), "Biblioteca")
        XCTAssertEqual(L10n.tr("adventure.primordial.title"), "Il Cristallo Primordiale")
        XCTAssertEqual(L10n.tr("adventure.shadow.title"), "Mare d’Ombra")
        XCTAssertEqual(L10n.tr("adventure.spoiler.title"), "Avvolta nella nebbia")
        XCTAssertEqual(
            L10n.tr("adventure.coming.subtitle"),
            "Lo scrittore è ancora al lavoro. Torna prossimamente per un’altra fantastica storia."
        )

        L10n.languageCode = "en"
        XCTAssertEqual(L10n.tr("adventures.title"), "Adventures")
        XCTAssertEqual(L10n.tr("library.title"), "Library")
        XCTAssertEqual(L10n.tr("adventure.primordial.title"), "The Primordial Crystal")
        XCTAssertFalse(L10n.tr("adventures.subtitle").isEmpty)
        XCTAssertFalse(L10n.tr("adventure.coming.subtitle").isEmpty)
        XCTAssertFalse(L10n.tr("adventure.spoiler.title").isEmpty)
    }
}
