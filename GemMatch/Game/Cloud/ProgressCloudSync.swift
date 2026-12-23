import Foundation
import Observation

/// Coordinates local `gemmatch.*` progress with iCloud Key-Value Store.
/// Sync is optional: if iCloud is off the app keeps working locally with no prompts.
@Observable
@MainActor
final class ProgressCloudSync {
    static let shared = ProgressCloudSync()

    private(set) var isCloudAvailable = false
    private(set) var didFinishInitialPull = false

    private var cloud: CloudKeyValueStoring
    private var defaults: UserDefaults
    private weak var progress: LevelProgressStore?
    private weak var language: AppLanguageStore?
    private var storeKit: StoreKitService
    private var observer: NSObjectProtocol?
    private var pushTask: Task<Void, Never>?
    private var now: () -> Date
    private var calendar: Calendar
    private let pushDelayNanoseconds: UInt64
    private let schedulesLaunchTimeout: Bool

    init(
        cloud: CloudKeyValueStoring = UbiquitousCloudKeyValueStore.shared,
        defaults: UserDefaults = .standard,
        storeKit: StoreKitService = .shared,
        now: @escaping () -> Date = Date.init,
        calendar: Calendar = .current,
        pushDelayNanoseconds: UInt64 = 400_000_000,
        schedulesLaunchTimeout: Bool = true
    ) {
        self.cloud = cloud
        self.defaults = defaults
        self.storeKit = storeKit
        self.now = now
        self.calendar = calendar
        self.pushDelayNanoseconds = pushDelayNanoseconds
        self.schedulesLaunchTimeout = schedulesLaunchTimeout
    }

    func start(
        progress: LevelProgressStore,
        language: AppLanguageStore,
        storeKit: StoreKitService = .shared
    ) {
        self.progress = progress
        self.language = language
        self.storeKit = storeKit

        progress.onLocalPersist = { [weak self] kind in
            self?.handleLocalChange(kind)
        }
        language.onPreferenceChanged = { [weak self] in
            self?.handleLocalChange(.settings)
        }

        if cloud.isAvailable {
            observeCloudChangesIfNeeded()
        }
        pullAndMerge(reason: .launch)
    }

    /// Call when the scene becomes active so a late iCloud sign-in can start syncing.
    func syncOnActive() {
        if cloud.isAvailable {
            observeCloudChangesIfNeeded()
        }
        pullAndMerge(reason: .becameActive)
    }

    func pullAndMerge(reason: PullReason) {
        guard let progress, let language else { return }

        isCloudAvailable = cloud.isAvailable
        guard cloud.isAvailable else {
            // Rule 1: no iCloud → stay fully local, no errors, no prompts.
            didFinishInitialPull = true
            return
        }

        _ = cloud.synchronize()

        let local = exportLocalSnapshot(progress: progress, language: language)
        let cloudSnapshot = readCloudSnapshot()

        if cloudSnapshot == nil {
            // iCloud empty: keep every local value. Upload only after the initial pull
            // window, otherwise a slow download could be overwritten by defaults.
            let alreadyPulled = defaults.bool(forKey: ProgressCloudKeys.Local.didFinishInitialPull)
            let mayUpload = reason == .externalChange
                || reason == .launchTimeoutFallback
                || alreadyPulled
            if mayUpload {
                var upload = local
                if upload.inventory.updatedAt == 0 {
                    upload.inventory.updatedAt = now().timeIntervalSince1970
                    defaults.set(upload.inventory.updatedAt, forKey: ProgressCloudKeys.Local.inventoryUpdatedAt)
                }
                if upload.settings.updatedAt == 0 {
                    upload.settings.updatedAt = now().timeIntervalSince1970
                    defaults.set(upload.settings.updatedAt, forKey: ProgressCloudKeys.Local.settingsUpdatedAt)
                }
                writeCloudSnapshot(upload)
                markInitialPullFinished()
            }
            return
        }

        let isFirstInventorySync = !defaults.bool(
            forKey: ProgressCloudKeys.Local.didCompleteFirstInventorySync
        )
        let today = DailyChallenge.dayKey(for: now(), calendar: calendar)
        let yesterdayDate = calendar.date(byAdding: .day, value: -1, to: now())
        let yesterday = yesterdayDate.map { DailyChallenge.dayKey(for: $0, calendar: calendar) }

        let merged = ProgressCloudMerger.merge(
            local: local,
            cloud: cloudSnapshot!,
            isFirstInventorySync: isFirstInventorySync,
            todayKey: today,
            yesterdayKey: yesterday
        )

        apply(merged, to: progress, language: language)
        writeCloudSnapshot(merged)
        defaults.set(true, forKey: ProgressCloudKeys.Local.didCompleteFirstInventorySync)
        markInitialPullFinished()
    }

    // MARK: - Internals

    enum PullReason {
        case launch
        case becameActive
        case externalChange
        case launchTimeoutFallback
        case localPush
    }

    private func handleLocalChange(_ kind: ProgressCloudChangeKind) {
        let timestamp = now().timeIntervalSince1970
        switch kind {
        case .inventory:
            defaults.set(timestamp, forKey: ProgressCloudKeys.Local.inventoryUpdatedAt)
        case .settings:
            defaults.set(timestamp, forKey: ProgressCloudKeys.Local.settingsUpdatedAt)
        case .progress, .daily:
            break
        }
        schedulePush()
    }

    private func schedulePush() {
        guard cloud.isAvailable else { return }
        guard didFinishInitialPull || defaults.bool(forKey: ProgressCloudKeys.Local.didFinishInitialPull) else {
            return
        }
        pushTask?.cancel()
        if pushDelayNanoseconds == 0 {
            pushLocalToCloud()
            return
        }
        pushTask = Task { [weak self] in
            guard let self else { return }
            try? await Task.sleep(nanoseconds: self.pushDelayNanoseconds)
            guard !Task.isCancelled else { return }
            self.pushLocalToCloud()
        }
    }

    private func pushLocalToCloud() {
        guard cloud.isAvailable else { return }
        // Merge again before writing so a concurrent cloud update cannot clobber max-progress.
        pullAndMerge(reason: .localPush)
    }

    private func exportLocalSnapshot(
        progress: LevelProgressStore,
        language: AppLanguageStore
    ) -> ProgressCloudSnapshot {
        var adventures: [String: AdventureCloudProgress] = [:]
        for id in [AdventureID.primordial, AdventureID.shadowSea] {
            adventures[id] = progress.exportAdventureProgress(for: id)
        }

        let inventoryUpdatedAt = defaults.object(forKey: ProgressCloudKeys.Local.inventoryUpdatedAt) as? Double
            ?? 0
        let settingsUpdatedAt = defaults.object(forKey: ProgressCloudKeys.Local.settingsUpdatedAt) as? Double
            ?? 0

        return ProgressCloudSnapshot(
            schemaVersion: ProgressCloudKeys.currentSchemaVersion,
            adventures: adventures,
            inventory: progress.exportInventory(
                processedTransactionIDs: storeKit.exportedProcessedTransactionIDs(),
                updatedAt: inventoryUpdatedAt
            ),
            daily: progress.exportDaily(),
            settings: progress.exportSettings(
                language: language.preference.rawValue,
                updatedAt: settingsUpdatedAt
            )
        )
    }

    private func readCloudSnapshot() -> ProgressCloudSnapshot? {
        guard let data = cloud.data(forKey: ProgressCloudKeys.payload) else { return nil }
        return ProgressCloudSnapshot.decode(from: data)
    }

    private func writeCloudSnapshot(_ snapshot: ProgressCloudSnapshot) {
        guard cloud.isAvailable else { return }
        guard let data = try? snapshot.encoded() else { return }
        cloud.set(data, forKey: ProgressCloudKeys.payload)
        if let versionData = try? JSONEncoder().encode(snapshot.schemaVersion) {
            cloud.set(versionData, forKey: ProgressCloudKeys.schemaVersion)
        }
        _ = cloud.synchronize()
    }

    private func apply(
        _ snapshot: ProgressCloudSnapshot,
        to progress: LevelProgressStore,
        language: AppLanguageStore
    ) {
        progress.applyCloudGameplayState(
            adventures: snapshot.adventures,
            inventory: snapshot.inventory,
            daily: snapshot.daily,
            musicEnabled: snapshot.settings.musicEnabled,
            sfxEnabled: snapshot.settings.sfxEnabled
        )
        language.applySyncedPreference(snapshot.settings.language)
        storeKit.applyProcessedTransactionIDs(snapshot.inventory.processedTransactionIDs)
        defaults.set(snapshot.inventory.updatedAt, forKey: ProgressCloudKeys.Local.inventoryUpdatedAt)
        defaults.set(snapshot.settings.updatedAt, forKey: ProgressCloudKeys.Local.settingsUpdatedAt)
    }

    private func markInitialPullFinished() {
        didFinishInitialPull = true
        defaults.set(true, forKey: ProgressCloudKeys.Local.didFinishInitialPull)
    }

    private func observeCloudChangesIfNeeded() {
        guard observer == nil else { return }
        observer = NotificationCenter.default.addObserver(
            forName: NSUbiquitousKeyValueStore.didChangeExternallyNotification,
            object: NSUbiquitousKeyValueStore.default,
            queue: .main
        ) { [weak self] notification in
            Task { @MainActor in
                self?.handleExternalChange(notification)
            }
        }

        guard schedulesLaunchTimeout else { return }
        // If the initial KVS notification never arrives, merge whatever is cached.
        Task { [weak self] in
            try? await Task.sleep(nanoseconds: 2_500_000_000)
            guard let self else { return }
            if !self.didFinishInitialPull, self.cloud.isAvailable {
                if self.readCloudSnapshot() != nil {
                    self.pullAndMerge(reason: .externalChange)
                } else {
                    self.pullAndMerge(reason: .launchTimeoutFallback)
                }
            }
        }
    }

    private func handleExternalChange(_ notification: Notification) {
        let reason = notification.userInfo?[NSUbiquitousKeyValueStoreChangeReasonKey] as? Int
        if reason == NSUbiquitousKeyValueStoreQuotaViolationChange {
            return
        }
        pullAndMerge(reason: .externalChange)
    }
}
