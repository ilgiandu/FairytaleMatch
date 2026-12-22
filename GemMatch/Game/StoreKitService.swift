import Foundation
import Observation
import StoreKit

@Observable
@MainActor
final class StoreKitService {
    static let shared = StoreKitService()

    private(set) var products: [Product] = []
    private(set) var isLoading = false
    private(set) var purchaseInFlightID: String?
    private(set) var lastErrorMessage: String?

    private var updatesTask: Task<Void, Never>?

    private init() {
        updatesTask = Task { await listenForTransactions() }
    }

    func product(for id: IAPProductID) -> Product? {
        products.first { $0.id == id.rawValue }
    }

    func displayPrice(for id: IAPProductID) -> String? {
        product(for: id)?.displayPrice
    }

    func loadProducts() async {
        isLoading = true
        lastErrorMessage = nil
        defer { isLoading = false }
        do {
            products = try await Product.products(for: IAPProductID.allIDs)
                .sorted { lhs, rhs in
                    let order = IAPProductID.allIDs
                    let li = order.firstIndex(of: lhs.id) ?? 0
                    let ri = order.firstIndex(of: rhs.id) ?? 0
                    return li < ri
                }
        } catch {
            lastErrorMessage = error.localizedDescription
            products = []
        }
    }

    @discardableResult
    func purchase(_ id: IAPProductID, progress: LevelProgressStore) async -> Bool {
        guard let product = product(for: id) else {
            lastErrorMessage = L10n.tr("iap.error.unavailable")
            await loadProducts()
            return false
        }
        guard purchaseInFlightID == nil else { return false }

        purchaseInFlightID = id.rawValue
        lastErrorMessage = nil
        defer { purchaseInFlightID = nil }

        do {
            let result = try await product.purchase()
            switch result {
            case .success(let verification):
                let transaction = try checkVerified(verification)
                apply(productID: id, to: progress)
                await transaction.finish()
                return true
            case .userCancelled, .pending:
                return false
            @unknown default:
                return false
            }
        } catch {
            lastErrorMessage = error.localizedDescription
            return false
        }
    }

    private func apply(productID: IAPProductID, to progress: LevelProgressStore) {
        switch productID {
        case .livesPack3:
            progress.addLives(IAPProductID.livesPackAmount)
        case .boosterMoves:
            progress.grantBooster(.extraMoves, count: IAPProductID.boosterPackCount)
        case .boosterBombs:
            progress.grantBooster(.bombPack, count: IAPProductID.boosterPackCount)
        case .boosterColor:
            progress.grantBooster(.colorBlast, count: IAPProductID.boosterPackCount)
        case .starterPack:
            progress.activateStarterPack()
        }
    }

    private func listenForTransactions() async {
        for await update in Transaction.updates {
            guard case .verified(let transaction) = update else { continue }
            if let id = IAPProductID(rawValue: transaction.productID) {
                // Consumables are fulfilled at purchase time; finish any unfinished ones.
                _ = id
            }
            await transaction.finish()
        }
    }

    private func checkVerified<T>(_ result: VerificationResult<T>) throws -> T {
        switch result {
        case .unverified:
            throw StoreError.failedVerification
        case .verified(let safe):
            return safe
        }
    }

    enum StoreError: Error {
        case failedVerification
    }
}
