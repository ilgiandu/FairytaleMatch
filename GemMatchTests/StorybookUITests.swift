import UIKit
import XCTest
@testable import GemMatch

@MainActor
final class StorybookUITests: XCTestCase {
    func testStorybookAssetsAreBundled() {
        XCTAssertNotNil(UIImage(named: StorybookCapInsets.buttonPrimaryAsset))
        XCTAssertNotNil(UIImage(named: StorybookCapInsets.buttonSecondaryAsset))
        XCTAssertNotNil(UIImage(named: StorybookCapInsets.panelAsset))
    }

    func testMenuAndHUDIconsAreBundled() {
        for name in StorybookIconAsset.all {
            guard let image = UIImage(named: name), let cgImage = image.cgImage else {
                return XCTFail("Missing icon \(name)")
            }
            XCTAssertEqual(cgImage.width, 1024, name)
            XCTAssertEqual(cgImage.height, 1024, name)
            XCTAssertNotEqual(cgImage.alphaInfo, .none, name)
            XCTAssertNotEqual(cgImage.alphaInfo, .noneSkipLast, name)
            XCTAssertNotEqual(cgImage.alphaInfo, .noneSkipFirst, name)
        }
    }

    func testHomeHeroAndTitleLogoAreBundledWithAlpha() {
        assertHomeBrandAsset(HomeBrandAsset.hero, width: 1297, height: 1216)
        assertHomeBrandAsset(HomeBrandAsset.titleLogo, width: 1186, height: 376)
    }

    func testHomeBrandLayoutKeepsHeroDominantAndLogoReadable() {
        let cases: [(String, CGSize, Bool)] = [
            ("classic", CGSize(width: 354, height: 560), false),
            ("duoClosed", CGSize(width: 418, height: 450), true),
            ("duoOpenPortrait", CGSize(width: 621, height: 680), false),
            ("duoOpenLandscape", CGSize(width: 390, height: 330), true),
            ("duoBookVertical", CGSize(width: 284, height: 820), true),
            ("duoBookHorizontal", CGSize(width: 903, height: 250), true),
            ("duoBookHorizontalShort", CGSize(width: 903, height: 108), true)
        ]

        for (name, available, compact) in cases {
            let metrics = HomeBrandLayout.resolve(available: available, compact: compact)
            XCTAssertLessThanOrEqual(metrics.hero.width, available.width + 0.5, name)
            XCTAssertLessThanOrEqual(metrics.titleLogo.width, available.width + 0.5, name)
            XCTAssertLessThanOrEqual(metrics.stackHeight, available.height + 0.5, name)
            XCTAssertGreaterThan(metrics.hero.height, metrics.titleLogo.height, name)
            if available.height >= 220 {
                XCTAssertGreaterThanOrEqual(
                    metrics.titleLogo.height,
                    compact ? HomeBrandLayout.minLogoHeightCompact - 0.5 : HomeBrandLayout.minLogoHeightRegular - 0.5,
                    name
                )
            } else {
                XCTAssertGreaterThanOrEqual(metrics.titleLogo.height, 28, name)
            }
            XCTAssertEqual(
                metrics.hero.width / metrics.hero.height,
                HomeBrandAsset.heroAspect,
                accuracy: 0.02,
                name
            )
            XCTAssertEqual(
                metrics.titleLogo.width / metrics.titleLogo.height,
                HomeBrandAsset.titleLogoAspect,
                accuracy: 0.02,
                name
            )
        }
    }

    func testHomeBrandLayoutKeepsTheLocalizedTaglineWhenItFits() {
        let roomy = HomeBrandLayout.resolve(available: CGSize(width: 354, height: 560), compact: false)
        XCTAssertTrue(roomy.showsTagline)

        let tight = HomeBrandLayout.resolve(available: CGSize(width: 390, height: 220), compact: true)
        XCTAssertFalse(tight.showsTagline)
        XCTAssertLessThanOrEqual(tight.stackHeight, 220.5)
    }

    func testMenuAndHUDTouchTargetsStayAtLeastFortyFourPoints() {
        XCTAssertGreaterThanOrEqual(StorybookIconMetrics.hudTouch, 44)
        XCTAssertGreaterThanOrEqual(StorybookIconMetrics.dock, 28)
        XCTAssertGreaterThanOrEqual(StorybookIconMetrics.hudButton, 24)
        XCTAssertGreaterThanOrEqual(StorybookIconMetrics.livesCompact, 24)
        XCTAssertGreaterThanOrEqual(StorybookIconMetrics.stars, 20)
    }

    func testPrimaryAndSecondaryButtonsKeepAFortyFourPointTouchFloor() {
        XCTAssertGreaterThanOrEqual(StorybookNineSlice.buttonImage(kind: .primary, height: 20)?.size.height ?? 0, 44)
        XCTAssertGreaterThanOrEqual(StorybookNineSlice.buttonImage(kind: .secondary, height: 20)?.size.height ?? 0, 44)
    }

    func testCapInsetsLeaveAStretchableCenterOnEachAsset() {
        assertStretchableCenter(
            imageName: StorybookCapInsets.buttonPrimaryAsset,
            insets: StorybookCapInsets.buttonPrimary
        )
        assertStretchableCenter(
            imageName: StorybookCapInsets.buttonSecondaryAsset,
            insets: StorybookCapInsets.buttonSecondary
        )
        assertStretchableCenter(
            imageName: StorybookCapInsets.panelAsset,
            insets: StorybookCapInsets.panel
        )
    }

    func testPrimaryButtonSliceKeepsTheLeftMedallionWhenWidthChanges() {
        guard let narrow = StorybookNineSlice.buttonImage(kind: .primary, height: 56),
              let wide = StorybookNineSlice.buttonImage(kind: .primary, height: 56)
        else {
            return XCTFail("Primary button slice missing")
        }

        let leftCap = StorybookNineSlice.scaledInsets(
            StorybookCapInsets.buttonPrimary,
            scale: CGFloat(421) / 56
        ).left
        let narrowImage = render(narrow, size: CGSize(width: 240, height: 56))
        let wideImage = render(wide, size: CGSize(width: 320, height: 56))
        assertCapRegionMatches(
            narrowImage,
            wideImage,
            capWidth: leftCap,
            height: 56
        )
    }

    func testPanelSliceKeepsTheTopLeftCornerWhenSizeChanges() {
        guard let panel = StorybookNineSlice.panelImage(),
              let source = UIImage(named: StorybookCapInsets.panelAsset),
              let cgImage = source.cgImage
        else {
            return XCTFail("Panel slice missing")
        }

        let scale = CGFloat(cgImage.width) / StorybookCapInsets.panelReferenceWidth
        let insets = StorybookNineSlice.scaledInsets(StorybookCapInsets.panel, scale: scale)
        let compact = render(panel, size: CGSize(width: 300, height: 280))
        let roomy = render(panel, size: CGSize(width: 360, height: 420))
        assertCornerMatches(
            compact,
            roomy,
            corner: CGSize(width: insets.left, height: insets.top)
        )
    }

    private func assertHomeBrandAsset(_ name: String, width: Int, height: Int) {
        guard let image = UIImage(named: name), let cgImage = image.cgImage else {
            return XCTFail("Missing home brand asset \(name)")
        }
        XCTAssertEqual(cgImage.width, width, name)
        XCTAssertEqual(cgImage.height, height, name)
        XCTAssertNotEqual(cgImage.alphaInfo, .none, name)
        XCTAssertNotEqual(cgImage.alphaInfo, .noneSkipLast, name)
        XCTAssertNotEqual(cgImage.alphaInfo, .noneSkipFirst, name)
    }

    private func assertStretchableCenter(imageName: String, insets: UIEdgeInsets) {
        guard let image = UIImage(named: imageName), let cgImage = image.cgImage else {
            return XCTFail("Missing asset \(imageName)")
        }
        let width = CGFloat(cgImage.width)
        let height = CGFloat(cgImage.height)
        XCTAssertGreaterThan(width - insets.left - insets.right, 80, imageName)
        XCTAssertGreaterThan(height - insets.top - insets.bottom, 40, imageName)
        XCTAssertGreaterThan(insets.left, 0, imageName)
        XCTAssertGreaterThan(insets.right, 0, imageName)
        XCTAssertGreaterThan(insets.top, 0, imageName)
        XCTAssertGreaterThan(insets.bottom, 0, imageName)
    }

    private func render(_ image: UIImage, size: CGSize) -> UIImage {
        let format = UIGraphicsImageRendererFormat.default()
        format.scale = 1
        format.opaque = false
        let renderer = UIGraphicsImageRenderer(size: size, format: format)
        return renderer.image { _ in
            image.draw(in: CGRect(origin: .zero, size: size))
        }
    }

    private func assertCapRegionMatches(
        _ first: UIImage,
        _ second: UIImage,
        capWidth: CGFloat,
        height: CGFloat
    ) {
        let sampleXs = [4, Int(capWidth * 0.45), Int(max(8, capWidth - 6))]
        let sampleYs = [Int(height * 0.25), Int(height * 0.5), Int(height * 0.75)]
        for x in sampleXs {
            for y in sampleYs {
                XCTAssertEqual(
                    pixel(first, x: x, y: y),
                    pixel(second, x: x, y: y),
                    "Left cap drifted at (\(x), \(y))"
                )
            }
        }
    }

    private func assertCornerMatches(_ first: UIImage, _ second: UIImage, corner: CGSize) {
        let sampleXs = [6, Int(corner.width * 0.4), Int(max(10, corner.width - 8))]
        let sampleYs = [6, Int(corner.height * 0.4), Int(max(10, corner.height - 8))]
        for x in sampleXs {
            for y in sampleYs {
                XCTAssertEqual(
                    pixel(first, x: x, y: y),
                    pixel(second, x: x, y: y),
                    "Panel corner drifted at (\(x), \(y))"
                )
            }
        }
    }

    private func pixel(_ image: UIImage, x: Int, y: Int) -> [UInt8] {
        guard let cgImage = image.cgImage else { return [] }
        guard x >= 0, y >= 0, x < cgImage.width, y < cgImage.height else { return [] }
        var data = [UInt8](repeating: 0, count: 4)
        let colorSpace = CGColorSpaceCreateDeviceRGB()
        guard let context = CGContext(
            data: &data,
            width: 1,
            height: 1,
            bitsPerComponent: 8,
            bytesPerRow: 4,
            space: colorSpace,
            bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
        ) else { return [] }
        context.draw(
            cgImage,
            in: CGRect(x: -x, y: -(cgImage.height - 1 - y), width: cgImage.width, height: cgImage.height)
        )
        return data
    }
}
