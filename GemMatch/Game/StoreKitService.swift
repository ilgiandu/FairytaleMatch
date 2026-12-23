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

    private let defaults: UserDefaults
    private let processedTransactionsKey = "gemmatch.iap.processedTransactionIDs"
    private var updatesTask: Task<Void, Never>?
    private var progress: LevelProgressStore?
    private var queuedTransactions: [Transaction] = []

    init(defaults: UserDefaults = .standard, startListener: Bool = true) {
        self.defaults = defaults
        if startListener {
            updatesTask = Task { await listenForTransactions() }
        }
    }

    /// Binds the live progress store so pending / Ask to Buy transactions can grant items.
    func attach(progress: LevelProgressStore) {
        self.progress = progress
        let queued = queuedTransactions
        queuedTransactions = []
        Task {
            for transaction in queued {
                await fulfill(transaction, progress: progress)
            }
            await deliverUnfinishedTransactions()
        }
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
                applyIfNeeded(
                    transactionID: transaction.id,
                    productID: id,
                    to: progress
                )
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

    /// Grants the purchased product once per StoreKit transaction id.
    @discardableResult
    func applyIfNeeded(
        transactionID: UInt64,
        productID: IAPProductID,
        to progress: LevelProgressStore
    ) -> Bool {
        guard !hasProcessed(transactionID) else { return false }
        apply(productID: productID, to: progress)
        markProcessed(transactionID)
        return true
    }

    func hasProcessed(_ transactionID: UInt64) -> Bool {
        processedIDs().contains(String(transactionID))
    }

    func exportedProcessedTransactionIDs() -> [String] {
        Array(processedIDs()).sorted()
    }

    /// Union-merge of IAP transaction ids so a restore never grants the same purchase twice.
    func applyProcessedTransactionIDs(_ ids: [String]) {
        let merged = processedIDs().union(ids)
        defaults.set(Array(merged).sorted(), forKey: processedTransactionsKey)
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
        await deliverUnfinishedTransactions()
        for await update in Transaction.updates {
            await handle(update)
        }
    }

    private func deliverUnfinishedTransactions() async {
        for await unfinished in Transaction.unfinished {
            await handle(unfinished)
        }
    }

    private func handle(_ result: VerificationResult<Transaction>) async {
        guard case .verified(let transaction) = result else { return }
        if let progress {
            await fulfill(transaction, progress: progress)
        } else {
            queuedTransactions.append(transaction)
        }
    }

    private func fulfill(_ transaction: Transaction, progress: LevelProgressStore) async {
        if let id = IAPProductID(rawValue: transaction.productID) {
            applyIfNeeded(
                transactionID: transaction.id,
                productID: id,
                to: progress
            )
        }
        await transaction.finish()
    }

    private func processedIDs() -> Set<String> {
        Set(defaults.stringArray(forKey: processedTransactionsKey) ?? [])
    }

    private func markProcessed(_ transactionID: UInt64) {
        var ids = processedIDs()
        ids.insert(String(transactionID))
        defaults.set(Array(ids).sorted(), forKey: processedTransactionsKey)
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
