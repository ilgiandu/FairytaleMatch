#if canImport(GoogleMobileAds)
import GoogleMobileAds
#endif
import Foundation

@MainActor
enum AdMobBootstrap {
    static func configureIfNeeded() {
        guard AdConsentCoordinator.shared.canRequestAds else { return }
        #if canImport(GoogleMobileAds)
        MobileAds.shared.start()
        Task { @MainActor in
            AdMobAdsService.shared.preloadAll()
        }
        #endif
    }
}
