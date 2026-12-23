import Foundation

/// Abstraction over iCloud Key-Value Store so tests can inject memory / unavailable stores.
protocol CloudKeyValueStoring: AnyObject {
    /// `false` when KVS cannot be used. Callers must no-op, never throw UI.
    var isAvailable: Bool { get }
    /// iCloud Drive identity; KVS can still work locally when this is nil (Simulator).
    var identityTokenPresent: Bool { get }
    var lastSynchronizeSucceeded: Bool { get }

    @discardableResult
    func synchronize() -> Bool

    func data(forKey key: String) -> Data?
    func set(_ data: Data?, forKey key: String)
    func object(forKey key: String) -> Any?
    var dictionaryRepresentation: [String: Any] { get }
}

/// Production wrapper. Missing iCloud is treated as “sync off”, never as an error.
final class UbiquitousCloudKeyValueStore: CloudKeyValueStoring {
    static let shared = UbiquitousCloudKeyValueStore()

    private let store: NSUbiquitousKeyValueStore
    private(set) var lastSynchronizeSucceeded = false

    init(store: NSUbiquitousKeyValueStore = .default) {
        self.store = store
    }

    var identityTokenPresent: Bool {
        FileManager.default.ubiquityIdentityToken != nil
    }

    /// KVS is not gated on `ubiquityIdentityToken` (that token is iCloud Drive).
    /// Simulator can persist Key-Value data locally across uninstall even without an account.
    /// On device, signed-out KVS no-ops; we still attempt access so a late sign-in can sync.
    var isAvailable: Bool {
        if identityTokenPresent { return true }
        #if targetEnvironment(simulator)
        return true
        #else
        return lastSynchronizeSucceeded || !store.dictionaryRepresentation.isEmpty
        #endif
    }

    @discardableResult
    func synchronize() -> Bool {
        lastSynchronizeSucceeded = store.synchronize()
        return lastSynchronizeSucceeded
    }

    func data(forKey key: String) -> Data? {
        store.data(forKey: key)
    }

    func set(_ data: Data?, forKey key: String) {
        if let data {
            store.set(data, forKey: key)
        } else {
            store.removeObject(forKey: key)
        }
    }

    func object(forKey key: String) -> Any? {
        store.object(forKey: key)
    }

    var dictionaryRepresentation: [String: Any] {
        store.dictionaryRepresentation
    }
}

/// In-memory stand-in used by unit tests.
final class MemoryCloudKeyValueStore: CloudKeyValueStoring {
    var isAvailable: Bool
    var identityTokenPresent: Bool
    private(set) var lastSynchronizeSucceeded = false
    private var storage: [String: Any] = [:]

    init(isAvailable: Bool = true) {
        self.isAvailable = isAvailable
        self.identityTokenPresent = isAvailable
    }

    @discardableResult
    func synchronize() -> Bool {
        lastSynchronizeSucceeded = isAvailable
        return isAvailable
    }

    func data(forKey key: String) -> Data? {
        guard isAvailable else { return nil }
        return storage[key] as? Data
    }

    func set(_ data: Data?, forKey key: String) {
        guard isAvailable else { return }
        if let data {
            storage[key] = data
        } else {
            storage.removeValue(forKey: key)
        }
    }

    func object(forKey key: String) -> Any? {
        guard isAvailable else { return nil }
        return storage[key]
    }

    var dictionaryRepresentation: [String: Any] {
        guard isAvailable else { return [:] }
        return storage
    }

    func reset() {
        storage.removeAll()
    }
}
