import UIKit
import XCTest
@testable import GemMatch

@MainActor
final class LevelLayoutTests: XCTestCase {
    func testLevelScreenIconsAreBundledWithAlpha() {
        for name in LevelIconAsset.screen {
            guard let image = UIImage(named: name), let cgImage = image.cgImage else {
                return XCTFail("Missing level icon \(name)")
            }
            XCTAssertEqual(cgImage.width, 1024, name)
            XCTAssertEqual(cgImage.height, 1024, name)
            XCTAssertNotEqual(cgImage.alphaInfo, .none, name)
            XCTAssertNotEqual(cgImage.alphaInfo, .noneSkipLast, name)
            XCTAssertNotEqual(cgImage.alphaInfo, .noneSkipFirst, name)
        }
    }

    func testPoseFamiliesMatchTheDeclaredCanvases() {
        XCTAssertEqual(LevelLayout.family(for: CGSize(width: 402, height: 778)), .compactPortrait)
        XCTAssertEqual(LevelLayout.family(for: CGSize(width: 382, height: 644)), .compactPortrait)
        XCTAssertEqual(LevelLayout.family(for: CGSize(width: 669, height: 835)), .largePortrait)
        XCTAssertEqual(LevelLayout.family(for: CGSize(width: 834, height: 1194)), .largePortrait)
        XCTAssertEqual(LevelLayout.family(for: CGSize(width: 778, height: 402)), .compactLandscape)
        XCTAssertEqual(LevelLayout.family(for: CGSize(width: 874, height: 402)), .compactLandscape)
        XCTAssertEqual(LevelLayout.family(for: CGSize(width: 951, height: 553)), .largeLandscape)
        XCTAssertEqual(LevelLayout.family(for: CGSize(width: 1194, height: 834)), .largeLandscape)
    }

    func testDeclaredPosesKeepTheExistingZigzagFamilies() {
        let poses: [(String, CGSize, LevelPlacement)] = [
            ("classicPortrait", CGSize(width: 402, height: 778), .scrollingZigzag),
            ("duoClosed", CGSize(width: 382, height: 644), .scrollingZigzag),
            ("duoOpenPortrait", CGSize(width: 669, height: 835), .wideZigzag),
            ("iPadPortrait", CGSize(width: 834, height: 1194), .wideZigzag),
            ("classicLandscape", CGSize(width: 778, height: 402), .scrollingZigzag),
            ("duoOpenLandscape", CGSize(width: 951, height: 553), .landscapeZigzag),
            ("iPadLandscape", CGSize(width: 1194, height: 834), .landscapeZigzag)
        ]

        for (name, canvas, placement) in poses {
            let metrics = LevelLayout.metrics(for: canvas)
            XCTAssertEqual(
                LevelLayout.placement(for: canvas, verticalHinge: false, horizontalHinge: false),
                placement,
                name
            )
            XCTAssertEqual(
                LevelLayout.placement(for: canvas, verticalHinge: true, horizontalHinge: false),
                .hingePane,
                name
            )
            XCTAssertEqual(
                LevelLayout.placement(for: canvas, verticalHinge: false, horizontalHinge: true),
                .hingePane,
                name
            )
            XCTAssertEqual(metrics.nodeStep, 112, name)
            XCTAssertEqual(metrics.trailBeads, 16, name)
            XCTAssertEqual(metrics.trailLineWidth, 4, name)
            XCTAssertGreaterThanOrEqual(metrics.chevron, 26, name)
            XCTAssertGreaterThanOrEqual(metrics.storyIcon, 26, name)
            XCTAssertGreaterThanOrEqual(metrics.nodeLock, 28, name)
            XCTAssertEqual(metrics.headerTitleSize, 24, name)

            let pathWidth = canvas.width - metrics.pathPaddingLeading - metrics.pathPaddingTrailing
            XCTAssertGreaterThan(pathWidth, 240, name)
            XCTAssertEqual(
                LevelLayout.amplitude(forPathWidth: pathWidth),
                min(104, pathWidth * 0.28),
                accuracy: 0.01,
                name
            )

            if canvas.width >= 700 {
                XCTAssertGreaterThanOrEqual(
                    metrics.headerPaddingTrailing,
                    LevelLayout.duoSideMenuTrailing,
                    name
                )
                XCTAssertGreaterThanOrEqual(
                    metrics.pathPaddingTrailing,
                    LevelLayout.duoSideMenuTrailing,
                    name
                )
            }
        }
    }

    func testZigzagGeometryStaysSharedAcrossStoriesAndFamilies() {
        XCTAssertEqual(LevelLayout.nodeStep, 112)
        XCTAssertEqual(LevelLayout.amplitudeCap, 104)
        XCTAssertEqual(LevelLayout.amplitudeFactor, 0.28)
        XCTAssertEqual(LevelLayout.trailBeads, 16)
        XCTAssertEqual(LevelLayout.plateSide, 78)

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
            let metrics = LevelLayout.metrics(for: canvas)
            let pathWidth = canvas.width - metrics.pathPaddingLeading - metrics.pathPaddingTrailing
            let amplitude = LevelLayout.amplitude(forPathWidth: pathWidth)
            let points = ChapterMapView.trailPoints(
                count: 10,
                width: pathWidth,
                amplitude: amplitude,
                step: metrics.nodeStep
            )
            XCTAssertEqual(points.count, 10)
            XCTAssertEqual(points[0].y, metrics.nodeStep / 2 + 9 * metrics.nodeStep, accuracy: 0.01)
            XCTAssertEqual(points[9].y, metrics.nodeStep / 2, accuracy: 0.01)
            XCTAssertEqual(points[0].x, pathWidth / 2 - amplitude, accuracy: 0.01)
            XCTAssertEqual(points[1].x, pathWidth / 2 + amplitude, accuracy: 0.01)
        }

        XCTAssertEqual(LevelCatalog.chapter(id: 1, adventureID: AdventureID.primordial)?.levels.count, 10)
        XCTAssertEqual(LevelCatalog.chapter(id: 1, adventureID: AdventureID.shadowSea)?.levels.count, 10)
        XCTAssertEqual(LevelCatalog.chapters(for: AdventureID.primordial).count, 5)
        XCTAssertEqual(LevelCatalog.chapters(for: AdventureID.shadowSea).count, 5)
    }

    func testLevelSourcesDeclareNoSystemSymbolsAndKeepExistingCopy() throws {
        let files = ["LevelMapView.swift", "LevelLayout.swift"]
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
            XCTAssertFalse(source.contains("lock.fill"), file)
            XCTAssertFalse(source.contains("chevron.left"), file)
            XCTAssertFalse(source.contains("book.fill"), file)
            XCTAssertFalse(source.contains("star.fill"), file)
            XCTAssertFalse(source.contains("MapGlassHeaderButton"), file)
            XCTAssertFalse(source.contains("MapTrailStroke"), file)
            XCTAssertFalse(source.contains("StarsView"), file)
            XCTAssertFalse(source.contains("MapTrailStyle"), file)
        }

        let view = try String(contentsOf: root.appendingPathComponent("LevelMapView.swift"), encoding: .utf8)
        XCTAssertTrue(view.contains("LevelIconAsset.lock"))
        XCTAssertTrue(view.contains("LevelIconAsset.story"))
        XCTAssertTrue(view.contains("StorybookIconAsset.chevron"))
        XCTAssertTrue(view.contains("StorybookIconAsset.stars"))
        XCTAssertTrue(view.contains("LevelGoldTrail"))
        XCTAssertTrue(view.contains("LevelStarsPill"))
        XCTAssertTrue(view.contains("LevelNodeStars"))
        XCTAssertTrue(view.contains("LevelStarShape"))
        XCTAssertTrue(view.contains("MapArt.levelPlate"))
        XCTAssertTrue(view.contains("MapTrailBeads"))
        XCTAssertTrue(view.contains("LivesBadge"))
        XCTAssertTrue(view.contains("isUnlocked"))
        XCTAssertTrue(view.contains("onPlay"))
        XCTAssertTrue(view.contains("design: .serif"))
        XCTAssertTrue(view.contains("LevelChrome.ivory"))
        XCTAssertTrue(view.contains("LevelChrome.gold"))
        XCTAssertTrue(view.contains("LevelChrome.night"))
        XCTAssertTrue(view.contains("a11y.back_chapters"))
        XCTAssertTrue(view.contains("a11y.reread_story"))
        XCTAssertTrue(view.contains("level.cap_label"))
        XCTAssertTrue(view.contains("ChapterMapView.trailPoints"))
    }

    func testLevelCopyStaysOnTheExistingLocalizedKeys() {
        let previous = L10n.languageCode
        defer { L10n.languageCode = previous }

        L10n.languageCode = "it"
        XCTAssertEqual(L10n.trf("level.cap_label", 1), "Cap. 1")
        XCTAssertEqual(L10n.tr("chapter.1.title"), "La scintilla")
        XCTAssertFalse(L10n.tr("a11y.back_chapters").isEmpty)
        XCTAssertFalse(L10n.tr("a11y.reread_story").isEmpty)

        L10n.languageCode = "en"
        XCTAssertEqual(L10n.trf("level.cap_label", 1), "Ch. 1")
        XCTAssertEqual(L10n.tr("chapter.1.title"), "The Spark")
        XCTAssertFalse(L10n.tr("a11y.back_chapters").isEmpty)
        XCTAssertFalse(L10n.tr("a11y.reread_story").isEmpty)
    }
}
