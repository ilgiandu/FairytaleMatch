import Foundation
import Observation

#if canImport(UserMessagingPlatform)
import UserMessagingPlatform
#endif

/// Gathers Google UMP consent before AdMob is initialized or ads are preloaded.
@Observable
@MainActor
final class AdConsentCoordinator {
    static let shared = AdConsentCoordinator()

    private(set) var didGatherConsent = false
    private(set) var canRequestAds = false
    private(set) var isPrivacyOptionsRequired = false

    private var isGathering = false
    private var didStartAds = false

    private init() {}

    func gatherConsentIfNeeded() async {
        guard !isGathering else { return }
        isGathering = true
        defer { isGathering = false }

        #if canImport(UserMessagingPlatform)
        let parameters = RequestParameters()
        do {
            try await ConsentInformation.shared.requestConsentInfoUpdate(with: parameters)
            refreshConsentFlags()
            // Returning users can start ads from the previous session while the form loads.
            startAdsIfAllowed()
            try await ConsentForm.loadAndPresentIfRequired(from: nil)
        } catch {
            // Keep the previous session's consent decision if the update fails.
        }
        refreshConsentFlags()
        #else
        canRequestAds = true
        isPrivacyOptionsRequired = false
        #endif

        didGatherConsent = true
        startAdsIfAllowed()
    }

    func presentPrivacyOptions() async {
        #if canImport(UserMessagingPlatform)
        do {
            try await ConsentForm.presentPrivacyOptionsForm(from: nil)
        } catch {
            return
        }
        refreshConsentFlags()
        startAdsIfAllowed()
        #endif
    }

    private func refreshConsentFlags() {
        #if canImport(UserMessagingPlatform)
        canRequestAds = ConsentInformation.shared.canRequestAds
        isPrivacyOptionsRequired = ConsentInformation.shared.privacyOptionsRequirementStatus == .required
        #endif
    }

    private func startAdsIfAllowed() {
        guard canRequestAds, !didStartAds else { return }
        didStartAds = true
        AdMobBootstrap.configureIfNeeded()
    }
}
