import Foundation

/// Abstraction over iCloud Key-Value Store so tests can inject memory / unavailable stores.
protocol CloudKeyValueStoring: AnyObject {
    /// `false` when the player is not signed into iCloud. Callers must no-op, never throw UI.
    var isAvailable: Bool { get }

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

    init(store: NSUbiquitousKeyValueStore = .default) {
        self.store = store
    }

    var isAvailable: Bool {
        FileManager.default.ubiquityIdentityToken != nil
    }

    @discardableResult
    func synchronize() -> Bool {
        guard isAvailable else { return false }
        return store.synchronize()
    }

    func data(forKey key: String) -> Data? {
        guard isAvailable else { return nil }
        return store.data(forKey: key)
    }

    func set(_ data: Data?, forKey key: String) {
        guard isAvailable else { return }
        if let data {
            store.set(data, forKey: key)
        } else {
            store.removeObject(forKey: key)
        }
    }

    func object(forKey key: String) -> Any? {
        guard isAvailable else { return nil }
        return store.object(forKey: key)
    }

    var dictionaryRepresentation: [String: Any] {
        guard isAvailable else { return [:] }
        return store.dictionaryRepresentation
    }
}

/// In-memory stand-in used by unit tests.
final class MemoryCloudKeyValueStore: CloudKeyValueStoring {
    var isAvailable: Bool
    private var storage: [String: Any] = [:]

    init(isAvailable: Bool = true) {
        self.isAvailable = isAvailable
    }

    @discardableResult
    func synchronize() -> Bool {
        isAvailable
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
