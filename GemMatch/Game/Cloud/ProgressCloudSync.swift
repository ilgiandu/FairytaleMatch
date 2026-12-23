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
    private(set) var lastSynchronizeSucceeded = false
    private(set) var lastSyncAt: Date?
    private(set) var lastCloudReadSummary = "nessun payload"
    private(set) var identityTokenPresent = false

    private var cloud: CloudKeyValueStoring
    private var defaults: UserDefaults
    private weak var progress: LevelProgressStore?
    private weak var language: AppLanguageStore?
    private var storeKit: StoreKitService
    private var observer: NSObjectProtocol?
    private var identityObserver: NSObjectProtocol?
    private var pushTask: Task<Void, Never>?
    private var retryTask: Task<Void, Never>?
    private var now: () -> Date
    private var calendar: Calendar
    private let pushDelayNanoseconds: UInt64
    private let schedulesLaunchTimeout: Bool

    init(
        cloud: CloudKeyValueStoring = UbiquitousCloudKeyValueStore.shared,
        defaults: UserDefaults = .standard,
        storeKit: StoreKitService? = nil,
        now: @escaping () -> Date = Date.init,
        calendar: Calendar = .current,
        pushDelayNanoseconds: UInt64 = 400_000_000,
        schedulesLaunchTimeout: Bool = true
    ) {
        self.cloud = cloud
        self.defaults = defaults
        self.storeKit = storeKit ?? .shared
        self.now = now
        self.calendar = calendar
        self.pushDelayNanoseconds = pushDelayNanoseconds
        self.schedulesLaunchTimeout = schedulesLaunchTimeout
    }

    func start(
        progress: LevelProgressStore,
        language: AppLanguageStore,
        storeKit: StoreKitService? = nil
    ) {
        self.progress = progress
        self.language = language
        self.storeKit = storeKit ?? .shared

        progress.onLocalPersist = { [weak self] kind in
            self?.handleLocalChange(kind)
        }
        language.onPreferenceChanged = { [weak self] in
            self?.handleLocalChange(.settings)
        }

        observeCloudChangesIfNeeded()
        observeIdentityChangesIfNeeded()
        pullAndMerge(reason: .launch)
    }

    /// Call when the scene becomes active so a late iCloud sign-in can start syncing.
    func syncOnActive() {
        observeCloudChangesIfNeeded()
        pullAndMerge(reason: .becameActive)
    }

    /// Push immediately when leaving the foreground so a following uninstall still has a payload.
    func flush() {
        pushTask?.cancel()
        guard cloud.isAvailable else { return }
        if didFinishInitialPull || defaults.bool(forKey: ProgressCloudKeys.Local.didFinishInitialPull) {
            pushLocalToCloud()
        } else {
            pullAndMerge(reason: .launchTimeoutFallback)
        }
        refreshDiagnostics()
    }

    func refreshDiagnostics() {
        identityTokenPresent = cloud.identityTokenPresent
        isCloudAvailable = cloud.isAvailable
        lastSynchronizeSucceeded = cloud.lastSynchronizeSucceeded
        if let snapshot = readCloudSnapshot() {
            lastCloudReadSummary = Self.summary(for: snapshot)
        } else if cloud.data(forKey: ProgressCloudKeys.payload) != nil {
            lastCloudReadSummary = "payload presente ma non decodificabile"
        } else {
            lastCloudReadSummary = "nessun payload"
        }
    }

    var debugStatusLines: [String] {
        let syncText: String
        if let lastSyncAt {
            syncText = lastSyncAt.formatted(date: .omitted, time: .standard)
        } else {
            syncText = "mai"
        }
        return [
            "iCloud KVS: \(isCloudAvailable ? "sì" : "no")",
            "Token iCloud Drive: \(identityTokenPresent ? "sì" : "no")",
            "synchronize(): \(lastSynchronizeSucceeded ? "ok" : "no")",
            "Ultimo sync: \(syncText)",
            "Letto da iCloud: \(lastCloudReadSummary)"
        ]
    }

    func pullAndMerge(reason: PullReason) {
        guard let progress, let language else { return }

        refreshDiagnostics()
        guard cloud.isAvailable else {
            // Rule 1: no iCloud → stay fully local, no errors, no prompts.
            didFinishInitialPull = true
            return
        }

        lastSynchronizeSucceeded = cloud.synchronize()
        lastSyncAt = now()

        let local = exportLocalSnapshot(progress: progress, language: language)
        let cloudSnapshot = readCloudSnapshot()
        refreshDiagnostics()

        if cloudSnapshot == nil {
            // iCloud empty or not yet downloaded: keep every local value.
            // Never upload a fresh/empty install over a payload that may still be in flight.
            let alreadyPulled = defaults.bool(forKey: ProgressCloudKeys.Local.didFinishInitialPull)
            let timedOut = reason == .launchTimeoutFallback || reason == .externalChange || alreadyPulled
            if timedOut {
                if local.hasAnyCloudData {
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
                }
                markInitialPullFinished()
            } else {
                scheduleCloudRetriesIfNeeded()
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
        refreshDiagnostics()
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
        lastSynchronizeSucceeded = cloud.synchronize()
        lastSyncAt = now()
        lastCloudReadSummary = Self.summary(for: snapshot)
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
        retryTask?.cancel()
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
    }

    private func observeIdentityChangesIfNeeded() {
        guard identityObserver == nil else { return }
        identityObserver = NotificationCenter.default.addObserver(
            forName: .NSUbiquityIdentityDidChange,
            object: nil,
            queue: .main
        ) { [weak self] _ in
            Task { @MainActor in
                self?.pullAndMerge(reason: .becameActive)
            }
        }
    }

    private func scheduleCloudRetriesIfNeeded() {
        guard schedulesLaunchTimeout else { return }
        guard retryTask == nil else { return }
        retryTask = Task { [weak self] in
            let delays: [UInt64] = [500_000_000, 1_000_000_000, 1_500_000_000, 3_000_000_000]
            for delay in delays {
                try? await Task.sleep(nanoseconds: delay)
                guard let self, !Task.isCancelled else { return }
                if self.didFinishInitialPull { return }
                if self.readCloudSnapshot() != nil {
                    self.pullAndMerge(reason: .externalChange)
                    return
                }
            }
            guard let self, !Task.isCancelled, !self.didFinishInitialPull else { return }
            self.retryTask = nil
            self.pullAndMerge(reason: .launchTimeoutFallback)
        }
    }

    private func handleExternalChange(_ notification: Notification) {
        let reason = notification.userInfo?[NSUbiquitousKeyValueStoreChangeReasonKey] as? Int
        if reason == NSUbiquitousKeyValueStoreQuotaViolationChange {
            return
        }
        pullAndMerge(reason: .externalChange)
    }

    private static func summary(for snapshot: ProgressCloudSnapshot) -> String {
        let primordial = snapshot.adventures[AdventureID.primordial] ?? .empty
        let stars = primordial.starsByLevel.values.reduce(0, +)
        let lives = snapshot.inventory.lives
        let moves = snapshot.inventory.boosters["extraMoves"] ?? 0
        let bombs = snapshot.inventory.boosters["bombPack"] ?? 0
        let color = snapshot.inventory.boosters["colorBlast"] ?? 0
        return "liv.\(primordial.unlockedLevel) stelle \(stars) vite \(lives) aiuti \(moves)/\(bombs)/\(color) completati \(primordial.clearedLevels.count)"
    }
}
