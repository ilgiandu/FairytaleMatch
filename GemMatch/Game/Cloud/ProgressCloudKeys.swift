import Foundation

/// iCloud KVS keys. Local `gemmatch.*` UserDefaults keys stay unchanged and are never reused here.
enum ProgressCloudKeys {
    static let schemaVersion = "gemmatch.kvs.schemaVersion"
    static let payload = "gemmatch.kvs.payload"

    /// Local-only bookkeeping for sync. Not written to iCloud.
    enum Local {
        static let inventoryUpdatedAt = "gemmatch.icloud.inventoryUpdatedAt"
        static let settingsUpdatedAt = "gemmatch.icloud.settingsUpdatedAt"
        static let didCompleteFirstInventorySync = "gemmatch.icloud.didCompleteFirstInventorySync"
        static let didFinishInitialPull = "gemmatch.icloud.didFinishInitialPull"
    }

    static let currentSchemaVersion = 1
}
