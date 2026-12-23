#if canImport(GoogleMobileAds)
import GoogleMobileAds
import UIKit

@MainActor
final class AdMobAdsService: NSObject, FullScreenContentDelegate {
    static let shared = AdMobAdsService()

    private(set) var isRewardedReady = false

    private var interstitialAd: InterstitialAd?
    private var rewardedAd: RewardedAd?

    private var interstitialContinuation: CheckedContinuation<Void, Never>?
    private var rewardedContinuation: CheckedContinuation<Bool, Error>?
    private var userEarnedReward = false

    private override init() {
        super.init()
    }

    func preloadAll() {
        guard AdConsentCoordinator.shared.canRequestAds else { return }
        preloadInterstitial()
        preloadRewarded()
    }

    @discardableResult
    func showInterstitialIfAvailable() async -> Bool {
        guard AdConsentCoordinator.shared.canRequestAds else { return false }
        if interstitialAd == nil {
            await loadInterstitialAndWait()
        }
        guard let interstitialAd, let presenter = UIApplication.shared.topViewController else {
            preloadInterstitial()
            return false
        }

        await withCheckedContinuation { continuation in
            interstitialContinuation = continuation
            interstitialAd.present(from: presenter)
        }
        return true
    }

    func showRewardedAd() async throws -> Bool {
        guard AdConsentCoordinator.shared.canRequestAds else {
            throw AdMobAdsError.notReady
        }
        if rewardedAd == nil {
            try await loadRewardedAndWait()
        }
        guard let rewardedAd else {
            throw AdMobAdsError.notReady
        }
        guard let presenter = UIApplication.shared.topViewController else {
            throw AdMobAdsError.presentationFailed
        }

        return try await withCheckedThrowingContinuation { continuation in
            rewardedContinuation = continuation
            userEarnedReward = false
            rewardedAd.present(from: presenter) { [weak self] in
                self?.userEarnedReward = true
            }
        }
    }

    private func preloadInterstitial() {
        guard AdConsentCoordinator.shared.canRequestAds else { return }
        guard interstitialAd == nil else { return }
        InterstitialAd.load(with: AdMobConfig.interstitialUnitID, request: Request()) { [weak self] ad, error in
            Task { @MainActor in
                if let error {
                    print("AdMob interstitial load failed: \(error.localizedDescription)")
                    self?.interstitialAd = nil
                    return
                }
                self?.interstitialAd = ad
                ad?.fullScreenContentDelegate = self
            }
        }
    }

    private func preloadRewarded() {
        guard AdConsentCoordinator.shared.canRequestAds else { return }
        guard rewardedAd == nil else { return }
        RewardedAd.load(with: AdMobConfig.rewardedUnitID, request: Request()) { [weak self] ad, error in
            Task { @MainActor in
                if let error {
                    print("AdMob rewarded load failed: \(error.localizedDescription)")
                    self?.rewardedAd = nil
                    self?.isRewardedReady = false
                    return
                }
                self?.rewardedAd = ad
                self?.isRewardedReady = ad != nil
                ad?.fullScreenContentDelegate = self
            }
        }
    }

    private func loadInterstitialAndWait() async {
        await withCheckedContinuation { (continuation: CheckedContinuation<Void, Never>) in
            InterstitialAd.load(with: AdMobConfig.interstitialUnitID, request: Request()) { [weak self] ad, error in
                Task { @MainActor in
                    if let error {
                        print("AdMob interstitial load failed: \(error.localizedDescription)")
                    }
                    self?.interstitialAd = ad
                    ad?.fullScreenContentDelegate = self
                    continuation.resume()
                }
            }
        }
    }

    private func loadRewardedAndWait() async throws {
        try await withCheckedThrowingContinuation { (continuation: CheckedContinuation<Void, Error>) in
            RewardedAd.load(with: AdMobConfig.rewardedUnitID, request: Request()) { [weak self] ad, error in
                Task { @MainActor in
                    if error != nil || ad == nil {
                        self?.isRewardedReady = false
                        continuation.resume(throwing: AdMobAdsError.notReady)
                        return
                    }
                    self?.rewardedAd = ad
                    self?.isRewardedReady = true
                    ad?.fullScreenContentDelegate = self
                    continuation.resume()
                }
            }
        }
    }

    func adDidDismissFullScreenContent(_ ad: FullScreenPresentingAd) {
        if interstitialContinuation != nil {
            interstitialAd = nil
            let continuation = interstitialContinuation
            interstitialContinuation = nil
            continuation?.resume()
            preloadInterstitial()
            return
        }

        rewardedAd = nil
        isRewardedReady = false
        let continuation = rewardedContinuation
        rewardedContinuation = nil
        continuation?.resume(returning: userEarnedReward)
        preloadRewarded()
    }

    func ad(_ ad: FullScreenPresentingAd, didFailToPresentFullScreenContentWithError error: Error) {
        if interstitialContinuation != nil {
            interstitialAd = nil
            let continuation = interstitialContinuation
            interstitialContinuation = nil
            continuation?.resume()
            preloadInterstitial()
            return
        }

        rewardedAd = nil
        isRewardedReady = false
        let continuation = rewardedContinuation
        rewardedContinuation = nil
        continuation?.resume(throwing: AdMobAdsError.presentationFailed)
        preloadRewarded()
    }
}

#else

@MainActor
final class AdMobAdsService {
    static let shared = AdMobAdsService()
    private(set) var isRewardedReady = false
    func preloadAll() {}
    func showInterstitialIfAvailable() async -> Bool { false }
    func showRewardedAd() async throws -> Bool { throw AdMobAdsError.notConfigured }
}

#endif

enum AdMobAdsError: Error {
    case notReady
    case presentationFailed
    case notConfigured
}
