import Foundation

#if canImport(AppTrackingTransparency)
import AppTrackingTransparency
#endif

enum AdMobTrackingAuthorization {
    static var isNotDetermined: Bool {
        #if canImport(AppTrackingTransparency)
        ATTrackingManager.trackingAuthorizationStatus == .notDetermined
        #else
        false
        #endif
    }

    @MainActor
    static func requestIfNeeded() async {
        #if canImport(AppTrackingTransparency)
        guard ATTrackingManager.trackingAuthorizationStatus == .notDetermined else { return }
        _ = await ATTrackingManager.requestTrackingAuthorization()
        #endif
    }
}
