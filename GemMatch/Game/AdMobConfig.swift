import Foundation

enum AdMobConfig {
    static let applicationID = "ca-app-pub-1389673687934629~8069895389"
    static let productionInterstitialUnitID = "ca-app-pub-1389673687934629/4570915335"
    static let productionRewardedUnitID = "ca-app-pub-1389673687934629/4915168295"

    static let testApplicationID = "ca-app-pub-3940256099942544~1458002511"
    static let testInterstitialUnitID = "ca-app-pub-3940256099942544/4411468910"
    static let testRewardedUnitID = "ca-app-pub-3940256099942544/1712485313"

    static let extraMovesReward = 3

    static var interstitialUnitID: String {
        #if DEBUG
        testInterstitialUnitID
        #else
        productionInterstitialUnitID
        #endif
    }

    static var rewardedUnitID: String {
        #if DEBUG
        testRewardedUnitID
        #else
        productionRewardedUnitID
        #endif
    }
}
