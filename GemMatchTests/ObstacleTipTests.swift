import UIKit
import XCTest
@testable import GemMatch

@MainActor
final class ObstacleTipTests: XCTestCase {
    func testEveryStoryObstacleHasLocalizedCopyAndApprovedArtwork() {
        let themes: [BoardTheme] = [.gems, .marineRelics]
        for theme in themes {
            for tip in ObstacleTipKind.allCases {
                XCTAssertFalse(tip.title(theme: theme).isEmpty, "\(tip) \(theme)")
                XCTAssertFalse(tip.message(theme: theme).isEmpty, "\(tip) \(theme)")
                let asset = tip.tipAssetName(theme: theme)
                guard let image = UIImage(named: asset), let cgImage = image.cgImage else {
                    return XCTFail("Missing obstacle tip artwork \(asset)")
                }
                XCTAssertEqual(cgImage.width, 1024, asset)
                XCTAssertEqual(cgImage.height, 1024, asset)
                XCTAssertNotEqual(cgImage.alphaInfo, .none, asset)
                XCTAssertNotEqual(cgImage.alphaInfo, .noneSkipLast, asset)
                XCTAssertNotEqual(cgImage.alphaInfo, .noneSkipFirst, asset)
            }
        }
    }

    func testMarineTipsStaySeparateFromCrystalTips() {
        XCTAssertEqual(ObstacleTipKind.ice.storageKey(theme: .gems), "ice")
        XCTAssertEqual(ObstacleTipKind.stone.storageKey(theme: .gems), "stone")
        XCTAssertEqual(ObstacleTipKind.chain.storageKey(theme: .gems), "chain")
        XCTAssertEqual(ObstacleTipKind.ice.storageKey(theme: .marineRelics), "foam")
        XCTAssertEqual(ObstacleTipKind.stone.storageKey(theme: .marineRelics), "coral")
        XCTAssertEqual(ObstacleTipKind.chain.storageKey(theme: .marineRelics), "tentacle")
    }

    func testAdsPrePromptIconIsTheProprietaryCatalogAsset() {
        XCTAssertEqual(StorybookIconAsset.ads, "IconAds")
        XCTAssertTrue(StorybookIconAsset.all.contains("IconAds"))
        XCTAssertGreaterThanOrEqual(StorybookIconMetrics.popupHero, 44)
    }
}
