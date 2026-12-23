import XCTest
@testable import GemMatch

@MainActor
final class ProgressCloudSyncTests: XCTestCase {
    private var suiteName: String!
    private var defaults: UserDefaults!
    private var cloud: MemoryCloudKeyValueStore!
    private var progress: LevelProgressStore!
    private var language: AppLanguageStore!
    private var storeKit: StoreKitService!
    private var sync: ProgressCloudSync!
    private var frozenNow: Date!

    override func setUp() async throws {
        try await super.setUp()
        suiteName = "gemmatch.tests.icloud.\(UUID().uuidString)"
        defaults = UserDefaults(suiteName: suiteName)
        defaults.removePersistentDomain(forName: suiteName)
        cloud = MemoryCloudKeyValueStore(isAvailable: true)
        frozenNow = Date(timeIntervalSince1970: 1_800_000_000)
        progress = LevelProgressStore(defaults: defaults)
        progress.selectAdventure(AdventureID.primordial)
        language = AppLanguageStore(defaults: defaults)
        storeKit = StoreKitService(defaults: defaults, startListener: false)
        sync = makeSync()
    }

    override func tearDown() async throws {
        defaults.removePersistentDomain(forName: suiteName)
        sync = nil
        storeKit = nil
        language = nil
        progress = nil
        cloud = nil
        defaults = nil
        suiteName = nil
        try await super.tearDown()
    }

    func testMigrationWithEmptyICloudUploadsLocalProgressWithoutLoss() {
        seedLocalCampaign(cleared: [1, 2, 3], stars: [1: 3, 2: 2, 3: 1], unlocked: 4)
        progress = LevelProgressStore(defaults: defaults)
        progress.selectAdventure(AdventureID.primordial)
        let livesBefore = progress.lives
        let starsBefore = progress.stars(for: 1)

        attachAndPull(reason: .launchTimeoutFallback)

        XCTAssertEqual(progress.clearedLevels, [1, 2, 3])
        XCTAssertEqual(progress.stars(for: 1), starsBefore)
        XCTAssertEqual(progress.highestUnlocked, 4)
        XCTAssertEqual(progress.lives, livesBefore)
        XCTAssertEqual(defaults.array(forKey: "gemmatch.clearedLevels") as? [Int], [1, 2, 3])

        let uploaded = decodeCloud()
        XCTAssertEqual(uploaded?.adventures[AdventureID.primordial]?.clearedLevels, [1, 2, 3])
        XCTAssertEqual(uploaded?.adventures[AdventureID.primordial]?.starsByLevel["1"], 3)
        XCTAssertEqual(uploaded?.adventures[AdventureID.primordial]?.unlockedLevel, 4)
    }

    func testMergeKeepsMaximumProgressFromBothSides() {
        seedLocalCampaign(cleared: [1, 2, 3], stars: [1: 1, 2: 3, 3: 1], unlocked: 4)
        progress = LevelProgressStore(defaults: defaults)
        progress.selectAdventure(AdventureID.primordial)

        var remote = ProgressCloudSnapshot.empty(now: frozenNow)
        remote.adventures[AdventureID.primordial] = AdventureCloudProgress(
            unlockedLevel: 6,
            clearedLevels: [3, 4, 5],
            starsByLevel: ["3": 3, "4": 2, "5": 1],
            seenIntros: [1],
            seenOutros: []
        )
        remote.adventures[AdventureID.shadowSea] = AdventureCloudProgress(
            unlockedLevel: 2,
            clearedLevels: [1],
            starsByLevel: ["1": 2],
            seenIntros: [],
            seenOutros: []
        )
        writeCloud(remote)

        attachAndPull(reason: .externalChange)

        XCTAssertEqual(progress.clearedLevels, [1, 2, 3, 4, 5])
        XCTAssertEqual(progress.stars(for: 1), 1)
        XCTAssertEqual(progress.stars(for: 2), 3)
        XCTAssertEqual(progress.stars(for: 3), 3)
        XCTAssertEqual(progress.stars(for: 4), 2)
        XCTAssertEqual(progress.highestUnlocked, 6)
        XCTAssertTrue(progress.isCleared(1, adventureID: AdventureID.shadowSea))
        XCTAssertEqual(
            LevelProgressStore(defaults: defaults).stars(for: 5),
            1
        )
    }

    func testFirstInventorySyncTakesHigherLivesAndBoosters() {
        defaults.set(2, forKey: "gemmatch.lives")
        defaults.set(
            ["extraMoves": 1, "bombPack": 4, "colorBlast": 0],
            forKey: "gemmatch.boosters"
        )
        defaults.set(true, forKey: "gemmatch.starterBoostersGranted")
        progress = LevelProgressStore(defaults: defaults)

        var remote = ProgressCloudSnapshot.empty(now: frozenNow)
        remote.inventory.lives = 7
        remote.inventory.boosters = ["extraMoves": 3, "bombPack": 1, "colorBlast": 2]
        remote.inventory.updatedAt = frozenNow.timeIntervalSince1970 - 50
        writeCloud(remote)

        attachAndPull(reason: .externalChange)

        XCTAssertEqual(progress.lives, 7)
        XCTAssertEqual(progress.boosterCount(.extraMoves), 3)
        XCTAssertEqual(progress.boosterCount(.bombPack), 4)
        XCTAssertEqual(progress.boosterCount(.colorBlast), 2)
        XCTAssertTrue(defaults.bool(forKey: "gemmatch.icloud.didCompleteFirstInventorySync"))
    }

    func testLaterInventoryConflictUsesExplicitTimestamp() {
        defaults.set(true, forKey: "gemmatch.icloud.didCompleteFirstInventorySync")
        defaults.set(6, forKey: "gemmatch.lives")
        defaults.set(
            ["extraMoves": 8, "bombPack": 8, "colorBlast": 8],
            forKey: "gemmatch.boosters"
        )
        defaults.set(true, forKey: "gemmatch.starterBoostersGranted")
        defaults.set(frozenNow.timeIntervalSince1970 - 10, forKey: "gemmatch.icloud.inventoryUpdatedAt")
        progress = LevelProgressStore(defaults: defaults)

        var remote = ProgressCloudSnapshot.empty(now: frozenNow)
        remote.inventory.lives = 1
        remote.inventory.boosters = ["extraMoves": 0, "bombPack": 1, "colorBlast": 0]
        remote.inventory.updatedAt = frozenNow.timeIntervalSince1970
        writeCloud(remote)

        attachAndPull(reason: .externalChange)

        XCTAssertEqual(progress.lives, 1, "Newer timestamp must win even when the value is lower")
        XCTAssertEqual(progress.boosterCount(.extraMoves), 0)
        XCTAssertEqual(progress.boosterCount(.bombPack), 1)
        XCTAssertEqual(progress.boosterCount(.colorBlast), 0)
    }

    func testUnavailableICloudLeavesLocalProgressUntouched() {
        seedLocalCampaign(cleared: [1, 2], stars: [1: 2, 2: 2], unlocked: 3)
        progress = LevelProgressStore(defaults: defaults)
        progress.selectAdventure(AdventureID.primordial)
        cloud.isAvailable = false

        attachAndPull(reason: .launch)
        sync.pullAndMerge(reason: .externalChange)

        XCTAssertFalse(sync.isCloudAvailable)
        XCTAssertEqual(progress.clearedLevels, [1, 2])
        XCTAssertEqual(progress.stars(for: 1), 2)
        XCTAssertNil(cloud.data(forKey: ProgressCloudKeys.payload))
        XCTAssertEqual(defaults.array(forKey: "gemmatch.clearedLevels") as? [Int], [1, 2])
    }

    func testMergerDocumentsMaxProgressAndTimestampRules() {
        let localAdventure = AdventureCloudProgress(
            unlockedLevel: 3,
            clearedLevels: [1, 2],
            starsByLevel: ["1": 1, "2": 3],
            seenIntros: [1],
            seenOutros: []
        )
        let cloudAdventure = AdventureCloudProgress(
            unlockedLevel: 2,
            clearedLevels: [1],
            starsByLevel: ["1": 3],
            seenIntros: [],
            seenOutros: [1]
        )
        let mergedAdventure = ProgressCloudMerger.mergeAdventure(local: localAdventure, cloud: cloudAdventure)
        XCTAssertEqual(mergedAdventure.clearedLevels, [1, 2])
        XCTAssertEqual(mergedAdventure.starsByLevel["1"], 3)
        XCTAssertEqual(mergedAdventure.starsByLevel["2"], 3)
        XCTAssertEqual(mergedAdventure.unlockedLevel, 3)
        XCTAssertEqual(mergedAdventure.seenOutros, [1])

        var localInventory = InventoryCloudState.fresh(now: frozenNow)
        localInventory.lives = 2
        localInventory.boosters["bombPack"] = 1
        localInventory.updatedAt = 10
        var cloudInventory = InventoryCloudState.fresh(now: frozenNow)
        cloudInventory.lives = 5
        cloudInventory.boosters["bombPack"] = 4
        cloudInventory.updatedAt = 20

        let first = ProgressCloudMerger.mergeInventory(
            local: localInventory,
            cloud: cloudInventory,
            isFirstSync: true
        )
        XCTAssertEqual(first.lives, 5)
        XCTAssertEqual(first.boosters["bombPack"], 4)

        let later = ProgressCloudMerger.mergeInventory(
            local: localInventory,
            cloud: cloudInventory,
            isFirstSync: false
        )
        XCTAssertEqual(later.lives, 5)
        XCTAssertEqual(later.updatedAt, 20)

        localInventory.updatedAt = 30
        localInventory.lives = 1
        let lastDevice = ProgressCloudMerger.mergeInventory(
            local: localInventory,
            cloud: cloudInventory,
            isFirstSync: false
        )
        XCTAssertEqual(lastDevice.lives, 1)
        XCTAssertEqual(lastDevice.updatedAt, 30)
    }

    func testShadowSeaUnlocksAfterPrimordialFinale() {
        let shadow = AdventureCatalog.adventure(id: AdventureID.shadowSea)
        XCTAssertEqual(shadow?.unlockAfterPrimordialLevel, 50)
        XCTAssertFalse(progress.isAdventurePlayable(id: AdventureID.shadowSea))
    }

    func testICloudRestoreKeepsBothStoriesAndUnlocksShadowSeaWhenPrimordialIsComplete() {
        var remote = ProgressCloudSnapshot.empty(now: frozenNow)
        remote.adventures[AdventureID.primordial] = AdventureCloudProgress(
            unlockedLevel: 50,
            clearedLevels: Array(1...50),
            starsByLevel: Dictionary(uniqueKeysWithValues: (1...50).map { (String($0), 2) }),
            seenIntros: [1, 2, 3, 4, 5],
            seenOutros: [1, 2, 3, 4, 5]
        )
        remote.adventures[AdventureID.shadowSea] = AdventureCloudProgress(
            unlockedLevel: 3,
            clearedLevels: [1, 2],
            starsByLevel: ["1": 3, "2": 1],
            seenIntros: [1],
            seenOutros: []
        )
        writeCloud(remote)

        defaults.removePersistentDomain(forName: suiteName)
        progress = LevelProgressStore(defaults: defaults)
        progress.selectAdventure(AdventureID.primordial)
        language = AppLanguageStore(defaults: defaults)
        storeKit = StoreKitService(defaults: defaults, startListener: false)
        sync = makeSync()

        attachAndPull(reason: .externalChange)

        XCTAssertEqual(progress.clearedLevels.count, 50)
        XCTAssertEqual(progress.stars(for: 50), 2)
        XCTAssertTrue(progress.isAdventurePlayable(id: AdventureID.shadowSea))
        XCTAssertTrue(progress.isCleared(1, adventureID: AdventureID.shadowSea))
        XCTAssertTrue(progress.isCleared(2, adventureID: AdventureID.shadowSea))
        XCTAssertEqual(
            LevelProgressStore(defaults: defaults).totalStars(for: AdventureID.shadowSea),
            4
        )
        XCTAssertEqual(decodeCloud()?.adventures[AdventureID.primordial]?.clearedLevels.count, 50)
        XCTAssertEqual(decodeCloud()?.adventures[AdventureID.shadowSea]?.clearedLevels, [1, 2])
        XCTAssertEqual(defaults.array(forKey: "gemmatch.clearedLevels") as? [Int], Array(1...50))
        XCTAssertEqual(defaults.array(forKey: "gemmatch.shadow_sea.clearedLevels") as? [Int], [1, 2])
    }

    func testCleanInstallRestoresLevelStarsLivesAndBoostersFromICloud() {
        var remote = ProgressCloudSnapshot.empty(now: frozenNow)
        remote.adventures[AdventureID.primordial] = AdventureCloudProgress(
            unlockedLevel: 2,
            clearedLevels: [1],
            starsByLevel: ["1": 3],
            seenIntros: [1],
            seenOutros: []
        )
        remote.inventory.lives = 3
        remote.inventory.boosters = ["extraMoves": 2, "bombPack": 4, "colorBlast": 1]
        remote.inventory.updatedAt = frozenNow.timeIntervalSince1970
        writeCloud(remote)

        defaults.removePersistentDomain(forName: suiteName)
        progress = LevelProgressStore(defaults: defaults)
        progress.selectAdventure(AdventureID.primordial)
        language = AppLanguageStore(defaults: defaults)
        storeKit = StoreKitService(defaults: defaults, startListener: false)
        sync = makeSync()

        attachAndPull(reason: .externalChange)

        XCTAssertEqual(progress.clearedLevels, [1])
        XCTAssertEqual(progress.stars(for: 1), 3)
        XCTAssertEqual(progress.highestUnlocked, 2)
        XCTAssertEqual(progress.lives, 3)
        XCTAssertEqual(progress.boosterCount(.extraMoves), 2)
        XCTAssertEqual(progress.boosterCount(.bombPack), 4)
        XCTAssertEqual(progress.boosterCount(.colorBlast), 1)
        #if DEBUG
        XCTAssertFalse(progress.debugUnlockAllContent)
        #endif
    }

    func testEmptyCleanInstallDoesNotOverwriteExistingICloudPayload() {
        var remote = ProgressCloudSnapshot.empty(now: frozenNow)
        remote.adventures[AdventureID.primordial] = AdventureCloudProgress(
            unlockedLevel: 3,
            clearedLevels: [1, 2],
            starsByLevel: ["1": 2, "2": 3],
            seenIntros: [],
            seenOutros: []
        )
        writeCloud(remote)

        attachAndPull(reason: .launch)
        XCTAssertEqual(decodeCloud()?.adventures[AdventureID.primordial]?.clearedLevels, [1, 2])

        defaults.removePersistentDomain(forName: suiteName)
        progress = LevelProgressStore(defaults: defaults)
        language = AppLanguageStore(defaults: defaults)
        storeKit = StoreKitService(defaults: defaults, startListener: false)
        sync = makeSync()
        attachAndPull(reason: .launchTimeoutFallback)

        XCTAssertEqual(decodeCloud()?.adventures[AdventureID.primordial]?.clearedLevels, [1, 2])
        XCTAssertEqual(progress.clearedLevels, [1, 2])
        XCTAssertEqual(progress.stars(for: 2), 3)
    }

    func testDebugUnlockAllStartsOffOnCleanInstall() {
        #if DEBUG
        XCTAssertFalse(progress.debugUnlockAllContent)
        progress.debugUnlockAllContent = true
        XCTAssertTrue(progress.debugUnlockAllContent)
        progress.debugUnlockAllContent = false
        XCTAssertFalse(progress.debugUnlockAllContent)
        let reloaded = LevelProgressStore(defaults: defaults)
        XCTAssertFalse(reloaded.debugUnlockAllContent)
        #endif
    }

    // MARK: - Helpers

    private func makeSync() -> ProgressCloudSync {
        ProgressCloudSync(
            cloud: cloud,
            defaults: defaults,
            storeKit: storeKit,
            now: { [frozenNow] in frozenNow ?? Date() },
            pushDelayNanoseconds: 0,
            schedulesLaunchTimeout: false
        )
    }

    private func attachAndPull(reason: ProgressCloudSync.PullReason) {
        sync.start(progress: progress, language: language, storeKit: storeKit)
        sync.pullAndMerge(reason: reason)
    }

    private func seedLocalCampaign(cleared: [Int], stars: [Int: Int], unlocked: Int) {
        defaults.set(unlocked, forKey: "gemmatch.unlockedLevel")
        defaults.set(cleared, forKey: "gemmatch.clearedLevels")
        var stored: [String: Int] = [:]
        for (id, value) in stars {
            stored[String(id)] = value
        }
        defaults.set(stored, forKey: "gemmatch.levelStars")
        defaults.set(true, forKey: "gemmatch.starterBoostersGranted")
    }

    private func writeCloud(_ snapshot: ProgressCloudSnapshot) {
        cloud.set(try! snapshot.encoded(), forKey: ProgressCloudKeys.payload)
    }

    private func decodeCloud() -> ProgressCloudSnapshot? {
        guard let data = cloud.data(forKey: ProgressCloudKeys.payload) else { return nil }
        return ProgressCloudSnapshot.decode(from: data)
    }
}
