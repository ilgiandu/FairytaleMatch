import SwiftUI

@main
struct GemMatchApp: App {
    @State private var language = AppLanguageStore.shared
    @State private var gameCenter = GameCenterService.shared
    @State private var store = StoreKitService.shared

    init() {
        AppLanguageStore.shared.applyDeviceLanguageOnLaunch()
        GameFeedback.prepare()
        HubMusicPlayer.shared.prepare()
        _ = DailyNotificationService.shared
        AdMobBootstrap.configureIfNeeded()
    }

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environment(language)
                .environment(gameCenter)
                .environment(store)
                .environment(\.locale, language.locale)
                .onAppear {
                    gameCenter.start()
                    DailyNotificationService.shared.rescheduleIfNeeded()
                    Task { await store.loadProducts() }
                    Task {
                        await AdMobTrackingAuthorization.requestIfNeeded()
                        AdMobAdsService.shared.preloadAll()
                    }
                }
        }
    }
}
