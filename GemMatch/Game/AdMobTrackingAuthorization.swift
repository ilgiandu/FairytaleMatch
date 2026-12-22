import Foundation

#if canImport(AppTrackingTransparency)
import AppTrackingTransparency
#endif

enum AdMobTrackingAuthorization {
    @MainActor
    static func requestIfNeeded() async {
        #if canImport(AppTrackingTransparency)
        guard ATTrackingManager.trackingAuthorizationStatus == .notDetermined else { return }
        _ = await ATTrackingManager.requestTrackingAuthorization()
        #endif
    }
}
