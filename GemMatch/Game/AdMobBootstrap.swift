#if canImport(GoogleMobileAds)
import GoogleMobileAds
#endif
import Foundation

enum AdMobBootstrap {
    static func configureIfNeeded() {
        #if canImport(GoogleMobileAds)
        MobileAds.shared.start()
        Task { @MainActor in
            AdMobAdsService.shared.preloadAll()
        }
        #endif
    }
}
