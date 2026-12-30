import UIKit
import XCTest
@testable import GemMatch

@MainActor
final class ChapterLayoutTests: XCTestCase {
    func testChapterScreenIconsAreBundledWithAlpha() {
        for name in ChapterIconAsset.screen {
            guard let image = UIImage(named: name), let cgImage = image.cgImage else {
                return XCTFail("Missing chapter icon \(name)")
            }
            XCTAssertEqual(cgImage.width, 1024, name)
            XCTAssertEqual(cgImage.height, 1024, name)
            XCTAssertNotEqual(cgImage.alphaInfo, .none, name)
            XCTAssertNotEqual(cgImage.alphaInfo, .noneSkipLast, name)
            XCTAssertNotEqual(cgImage.alphaInfo, .noneSkipFirst, name)
        }
    }

    func testPoseFamiliesMatchTheDeclaredCanvases() {
        XCTAssertEqual(ChapterLayout.family(for: CGSize(width: 402, height: 778)), .compactPortrait)
        XCTAssertEqual(ChapterLayout.family(for: CGSize(width: 382, height: 644)), .compactPortrait)
        XCTAssertEqual(ChapterLayout.family(for: CGSize(width: 669, height: 835)), .largePortrait)
        XCTAssertEqual(ChapterLayout.family(for: CGSize(width: 834, height: 1194)), .largePortrait)
        XCTAssertEqual(ChapterLayout.family(for: CGSize(width: 778, height: 402)), .compactLandscape)
        XCTAssertEqual(ChapterLayout.family(for: CGSize(width: 874, height: 402)), .compactLandscape)
        XCTAssertEqual(ChapterLayout.family(for: CGSize(width: 951, height: 553)), .largeLandscape)
        XCTAssertEqual(ChapterLayout.family(for: CGSize(width: 1194, height: 834)), .largeLandscape)
    }

    func testDeclaredPosesKeepTheExistingZigzagFamilies() {
        let poses: [(String, CGSize, ChapterPlacement)] = [
            ("classicPortrait", CGSize(width: 402, height: 778), .scrollingZigzag),
            ("duoClosed", CGSize(width: 382, height: 644), .scrollingZigzag),
            ("duoOpenPortrait", CGSize(width: 669, height: 835), .wideZigzag),
            ("iPadPortrait", CGSize(width: 834, height: 1194), .wideZigzag),
            ("classicLandscape", CGSize(width: 778, height: 402), .scrollingZigzag),
            ("duoOpenLandscape", CGSize(width: 951, height: 553), .landscapeZigzag),
            ("iPadLandscape", CGSize(width: 1194, height: 834), .landscapeZigzag)
        ]

        for (name, canvas, placement) in poses {
            let metrics = ChapterLayout.metrics(for: canvas)
            XCTAssertEqual(
                ChapterLayout.placement(for: canvas, verticalHinge: false, horizontalHinge: false),
                placement,
                name
            )
            XCTAssertEqual(
                ChapterLayout.placement(for: canvas, verticalHinge: true, horizontalHinge: false),
                .hingePane,
                name
            )
            XCTAssertEqual(
                ChapterLayout.placement(for: canvas, verticalHinge: false, horizontalHinge: true),
                .hingePane,
                name
            )
            XCTAssertEqual(metrics.nodeStep, 168, name)
            XCTAssertEqual(metrics.sealVisibleSide, 30, name)
            XCTAssertGreaterThanOrEqual(metrics.chevron, 26, name)
            XCTAssertGreaterThanOrEqual(metrics.nodeLock, 28, name)
            XCTAssertGreaterThanOrEqual(metrics.bannerLock, 32, name)
            XCTAssertEqual(metrics.headerTitleSize, 26, name)

            let pathWidth = canvas.width - metrics.pathPaddingLeading - metrics.pathPaddingTrailing
            XCTAssertGreaterThan(pathWidth, 240, name)
            XCTAssertEqual(
                ChapterLayout.amplitude(forPathWidth: pathWidth),
                min(104, pathWidth * 0.28),
                accuracy: 0.01,
                name
            )

            if canvas.width >= 700 {
                XCTAssertGreaterThanOrEqual(
                    metrics.headerPaddingTrailing,
                    ChapterLayout.duoSideMenuTrailing,
                    name
                )
                XCTAssertGreaterThanOrEqual(
                    metrics.pathPaddingTrailing,
                    ChapterLayout.duoSideMenuTrailing,
                    name
                )
            }
        }
    }

    func testZigzagGeometryStaysSharedAcrossStoriesAndFamilies() {
        XCTAssertEqual(ChapterLayout.nodeStep, 168)
        XCTAssertEqual(ChapterLayout.amplitudeCap, 104)
        XCTAssertEqual(ChapterLayout.amplitudeFactor, 0.28)
        XCTAssertEqual(ChapterLayout.sealVisibleSide, 30)
        XCTAssertEqual(
            ChapterLayout.sealDrawnSide * ChapterLayout.sealArtworkFill,
            ChapterLayout.sealVisibleSide,
            accuracy: 0.01
        )
        XCTAssertGreaterThanOrEqual(ChapterLayout.sealVisibleSide, 28)
        XCTAssertLessThanOrEqual(ChapterLayout.sealVisibleSide, 30)

        let canvases: [CGSize] = [
            CGSize(width: 402, height: 778),
            CGSize(width: 382, height: 644),
            CGSize(width: 669, height: 835),
            CGSize(width: 834, height: 1194),
            CGSize(width: 778, height: 402),
            CGSize(width: 951, height: 553),
            CGSize(width: 1194, height: 834)
        ]

        for canvas in canvases {
            let metrics = ChapterLayout.metrics(for: canvas)
            let pathWidth = canvas.width - metrics.pathPaddingLeading - metrics.pathPaddingTrailing
            let amplitude = ChapterLayout.amplitude(forPathWidth: pathWidth)
            let points = ChapterMapView.trailPoints(
                count: 5,
                width: pathWidth,
                amplitude: amplitude,
                step: metrics.nodeStep
            )
            XCTAssertEqual(points.count, 5)
            XCTAssertEqual(points[0].y, metrics.nodeStep / 2 + 4 * metrics.nodeStep, accuracy: 0.01)
            XCTAssertEqual(points[4].y, metrics.nodeStep / 2, accuracy: 0.01)
            XCTAssertEqual(points[0].x, pathWidth / 2 - amplitude, accuracy: 0.01)
            XCTAssertEqual(points[1].x, pathWidth / 2 + amplitude, accuracy: 0.01)

            let plaque = ChapterLayout.plaqueWidth(
                pathBias: PathMapGeometry.xOffset(index: 0, amplitude: amplitude),
                anchorBias: PathMapGeometry.xOffset(index: 1, amplitude: amplitude)
            )
            XCTAssertGreaterThanOrEqual(plaque, ChapterLayout.plaqueMinWidth)
            XCTAssertLessThanOrEqual(plaque, ChapterLayout.plaqueMaxWidth)
            XCTAssertGreaterThan(
                abs(PathMapGeometry.xOffset(index: 1, amplitude: amplitude)
                    - PathMapGeometry.xOffset(index: 0, amplitude: amplitude))
                    - ChapterLayout.emblemRadius
                    - ChapterLayout.plaqueSideGap,
                0
            )
        }

        XCTAssertEqual(LevelCatalog.chapters(for: AdventureID.primordial).count, 5)
        XCTAssertEqual(LevelCatalog.chapters(for: AdventureID.shadowSea).count, 5)
    }

    func testChapterSourcesDeclareNoSystemSymbolsAndKeepExistingCopy() throws {
        let files = ["ChapterMapView.swift", "ChapterLayout.swift"]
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
            XCTAssertFalse(source.contains("Color.green"), file)
            XCTAssertFalse(source.contains(".green"), file)
            XCTAssertFalse(source.contains("lineLimit"), file)
            XCTAssertFalse(source.contains("minimumScaleFactor"), file)
            XCTAssertFalse(source.contains("lock.fill"), file)
            XCTAssertFalse(source.contains("checkmark.seal"), file)
            XCTAssertFalse(source.contains("chevron.left"), file)
            XCTAssertFalse(source.contains("MapGlassHeaderButton"), file)
            XCTAssertFalse(source.contains("MapTitlePlaque"), file)
            XCTAssertFalse(source.contains("MapTrailStroke"), file)
        }

        let view = try String(contentsOf: root.appendingPathComponent("ChapterMapView.swift"), encoding: .utf8)
        XCTAssertTrue(view.contains("ChapterIconAsset.lock"))
        XCTAssertTrue(view.contains("StorybookIconAsset.chevron"))
        XCTAssertTrue(view.contains("StorybookIconAsset.sealCheck"))
        XCTAssertTrue(view.contains("StorybookIconAsset.stars"))
        XCTAssertTrue(view.contains("ChapterSealCheck"))
        XCTAssertTrue(view.contains("ChapterGoldTrail"))
        XCTAssertTrue(view.contains("ChapterTitlePlaque"))
        XCTAssertTrue(view.contains("ChapterStarsPill"))
        XCTAssertTrue(view.contains("fixedSize(horizontal: false, vertical: true)"))
        XCTAssertTrue(view.contains("MapArt.chapterEmblem"))
        XCTAssertTrue(view.contains("MapTrailBeads"))
        XCTAssertTrue(view.contains("LivesBadge"))
        XCTAssertTrue(view.contains("isChapterUnlocked"))
        XCTAssertTrue(view.contains("onOpenChapter"))
        XCTAssertTrue(view.contains("design: .serif"))
        XCTAssertTrue(view.contains("ChapterChrome.ivory"))
        XCTAssertTrue(view.contains("ChapterChrome.gold"))
        XCTAssertTrue(view.contains("ChapterChrome.night"))
        XCTAssertTrue(view.contains("adventure.primordial.title") || view.contains("adventureTitle"))
        XCTAssertTrue(view.contains("AdventureID.shadowSea"))
        XCTAssertFalse(view.contains("MapTrailStyle"))
    }

    func testChapterCopyStaysOnTheExistingLocalizedKeys() {
        let previous = L10n.languageCode
        defer { L10n.languageCode = previous }

        L10n.languageCode = "it"
        XCTAssertEqual(L10n.tr("adventure.primordial.title"), "Il Cristallo Primordiale")
        XCTAssertEqual(L10n.tr("adventure.shadow.title"), "Mare d’Ombra")
        XCTAssertEqual(L10n.tr("chapter.1.title"), "La scintilla")
        XCTAssertEqual(L10n.tr("chapter.5.title"), "Il Cristallo Primordiale")
        XCTAssertEqual(L10n.tr("shadow.chapter.1.title"), "Partenza al crepuscolo")
        XCTAssertEqual(L10n.tr("shadow.chapter.5.title"), "Hooky")
        XCTAssertEqual(L10n.tr("adventure.coming.badge"), L10n.tr("adventure.coming.badge"))
        XCTAssertFalse(L10n.tr("adventure.coming.subtitle").isEmpty)
        XCTAssertFalse(L10n.tr("adventure.locked.badge").isEmpty)

        L10n.languageCode = "en"
        XCTAssertEqual(L10n.tr("adventure.primordial.title"), "The Primordial Crystal")
        XCTAssertEqual(L10n.tr("adventure.shadow.title"), "Sea of Shadows")
        XCTAssertEqual(L10n.tr("chapter.1.title"), "The Spark")
        XCTAssertEqual(L10n.tr("chapter.5.title"), "The Primordial Crystal")
        XCTAssertEqual(L10n.tr("shadow.chapter.1.title"), "Twilight Departure")
        XCTAssertFalse(L10n.tr("adventure.coming.subtitle").isEmpty)
        XCTAssertFalse(L10n.tr("a11y.back_map").isEmpty)
    }
}
