import Foundation

/// Explicit conflict rules. There is no implicit “last writer wins” on the KVS blob:
/// every pull decodes both sides and applies these functions.
enum ProgressCloudMerger {
    /// Story progress never goes backwards: union of cleared levels, max stars, max unlock.
    static func mergeAdventure(
        local: AdventureCloudProgress,
        cloud: AdventureCloudProgress
    ) -> AdventureCloudProgress {
        let cleared = Set(local.clearedLevels).union(cloud.clearedLevels)
        var stars = local.starsByLevel
        for (level, value) in cloud.starsByLevel {
            stars[level] = max(stars[level] ?? 0, min(3, max(0, value)))
        }
        for (level, value) in stars {
            stars[level] = min(3, max(0, value))
        }
        for id in cleared where stars[String(id)] == nil {
            stars[String(id)] = 1
        }

        let unlockedFromClears = (cleared.max() ?? 0) + 1
        let unlocked = max(1, local.unlockedLevel, cloud.unlockedLevel, unlockedFromClears)

        return AdventureCloudProgress(
            unlockedLevel: unlocked,
            clearedLevels: Array(cleared).sorted(),
            starsByLevel: stars,
            seenIntros: Array(Set(local.seenIntros).union(cloud.seenIntros)).sorted(),
            seenOutros: Array(Set(local.seenOutros).union(cloud.seenOutros)).sorted()
        )
    }

    /// Lives and boosters:
    /// - clean reinstall (`preferCloudOnFreshInstall`): take the iCloud inventory as-is;
    /// - first sync (`isFirstSync == true`): the higher value wins, so a purchase is never lost;
    /// - later syncs: the side with the newer explicit `updatedAt` wins;
    /// - equal timestamps: higher lives / boosters win.
    /// Processed IAP ids are always unioned. Infinite-lives expiry takes the later date on first sync,
    /// then follows the winning timestamp.
    static func mergeInventory(
        local: InventoryCloudState,
        cloud: InventoryCloudState,
        isFirstSync: Bool,
        preferCloudOnFreshInstall: Bool = false
    ) -> InventoryCloudState {
        let processed = Array(
            Set(local.processedTransactionIDs).union(cloud.processedTransactionIDs)
        ).sorted()

        // Reinstall: local defaults must not win over a real iCloud inventory.
        if preferCloudOnFreshInstall {
            var winner = cloud
            winner.processedTransactionIDs = processed
            return winner
        }

        if isFirstSync {
            return mergeInventoryTakingMaximum(local: local, cloud: cloud, processed: processed)
        }

        if local.updatedAt > cloud.updatedAt {
            var winner = local
            winner.processedTransactionIDs = processed
            return winner
        }
        if cloud.updatedAt > local.updatedAt {
            var winner = cloud
            winner.processedTransactionIDs = processed
            return winner
        }
        return mergeInventoryTakingMaximum(local: local, cloud: cloud, processed: processed)
    }

    /// Daily clear / stamps: keep today’s clear, max stars, and the stronger still-valid streak.
    static func mergeDaily(
        local: DailyCloudState,
        cloud: DailyCloudState,
        todayKey: String,
        yesterdayKey: String?
    ) -> DailyCloudState {
        let clearedDay: String?
        let stars: Int
        if local.clearedDay == todayKey || cloud.clearedDay == todayKey {
            clearedDay = todayKey
            let localStars = local.clearedDay == todayKey ? local.stars : 0
            let cloudStars = cloud.clearedDay == todayKey ? cloud.stars : 0
            stars = max(localStars, cloudStars)
        } else if let localDay = local.clearedDay, let cloudDay = cloud.clearedDay {
            if localDay >= cloudDay {
                clearedDay = localDay
                stars = local.stars
            } else {
                clearedDay = cloudDay
                stars = cloud.stars
            }
        } else {
            clearedDay = local.clearedDay ?? cloud.clearedDay
            stars = local.clearedDay != nil ? local.stars : cloud.stars
        }

        let stamps = mergeStamps(
            local: local,
            cloud: cloud,
            todayKey: todayKey,
            yesterdayKey: yesterdayKey
        )

        return DailyCloudState(
            clearedDay: clearedDay,
            stars: max(0, stars),
            stampCount: stamps.count,
            stampDay: stamps.day
        )
    }

    /// Settings use an explicit timestamp. Newer `updatedAt` wins. Equal timestamps keep local.
    static func mergeSettings(
        local: SettingsCloudState,
        cloud: SettingsCloudState
    ) -> SettingsCloudState {
        if cloud.updatedAt > local.updatedAt {
            return cloud
        }
        return local
    }

    static func merge(
        local: ProgressCloudSnapshot,
        cloud: ProgressCloudSnapshot,
        isFirstInventorySync: Bool,
        todayKey: String,
        yesterdayKey: String?
    ) -> ProgressCloudSnapshot {
        var adventures: [String: AdventureCloudProgress] = [:]
        let adventureIDs = Set(local.adventures.keys)
            .union(cloud.adventures.keys)
            .union([AdventureID.primordial, AdventureID.shadowSea])
        for id in adventureIDs {
            adventures[id] = mergeAdventure(
                local: local.adventures[id] ?? .empty,
                cloud: cloud.adventures[id] ?? .empty
            )
        }

        return ProgressCloudSnapshot(
            schemaVersion: max(local.schemaVersion, cloud.schemaVersion, ProgressCloudKeys.currentSchemaVersion),
            adventures: adventures,
            inventory: mergeInventory(
                local: local.inventory,
                cloud: cloud.inventory,
                isFirstSync: isFirstInventorySync,
                preferCloudOnFreshInstall: !local.hasAnyCloudData && local.inventory.updatedAt == 0
            ),
            daily: mergeDaily(
                local: local.daily,
                cloud: cloud.daily,
                todayKey: todayKey,
                yesterdayKey: yesterdayKey
            ),
            settings: mergeSettings(local: local.settings, cloud: cloud.settings)
        )
    }

    // MARK: - Private

    private static func mergeInventoryTakingMaximum(
        local: InventoryCloudState,
        cloud: InventoryCloudState,
        processed: [String]
    ) -> InventoryCloudState {
        var boosters: [String: Int] = [:]
        for kind in BoosterKind.allCases {
            let localCount = max(0, local.boosters[kind.rawValue] ?? 0)
            let cloudCount = max(0, cloud.boosters[kind.rawValue] ?? 0)
            boosters[kind.rawValue] = max(localCount, cloudCount)
        }

        let lives = min(
            LevelProgressStore.absoluteMaxLives,
            max(0, local.lives, cloud.lives)
        )
        let lifeTimer: Double?
        if lives >= LevelProgressStore.maxLives {
            lifeTimer = nil
        } else if local.lives == lives {
            lifeTimer = local.lifeTimerStart ?? cloud.lifeTimerStart
        } else {
            lifeTimer = cloud.lifeTimerStart ?? local.lifeTimerStart
        }

        let infinite: Double?
        switch (local.infiniteLivesUntil, cloud.infiniteLivesUntil) {
        case let (l?, c?):
            infinite = max(l, c)
        case let (l?, nil):
            infinite = l
        case let (nil, c?):
            infinite = c
        case (nil, nil):
            infinite = nil
        }

        return InventoryCloudState(
            lives: lives,
            lifeTimerStart: lifeTimer,
            boosters: boosters,
            infiniteLivesUntil: infinite,
            processedTransactionIDs: processed,
            updatedAt: max(local.updatedAt, cloud.updatedAt)
        )
    }

    private static func mergeStamps(
        local: DailyCloudState,
        cloud: DailyCloudState,
        todayKey: String,
        yesterdayKey: String?
    ) -> (count: Int, day: String?) {
        func isAlive(_ day: String?) -> Bool {
            guard let day else { return false }
            if day == todayKey { return true }
            if let yesterdayKey, day == yesterdayKey { return true }
            return false
        }

        let localAlive = isAlive(local.stampDay)
        let cloudAlive = isAlive(cloud.stampDay)

        switch (localAlive, cloudAlive) {
        case (true, true):
            if local.stampDay == cloud.stampDay {
                let count = max(local.stampCount, cloud.stampCount)
                return (min(LevelProgressStore.dailyStampSlots, count), local.stampDay)
            }
            // Prefer the stamp collected today; otherwise the higher count.
            if local.stampDay == todayKey, cloud.stampDay != todayKey {
                return (local.stampCount, local.stampDay)
            }
            if cloud.stampDay == todayKey, local.stampDay != todayKey {
                return (cloud.stampCount, cloud.stampDay)
            }
            if local.stampCount >= cloud.stampCount {
                return (local.stampCount, local.stampDay)
            }
            return (cloud.stampCount, cloud.stampDay)
        case (true, false):
            return (local.stampCount, local.stampDay)
        case (false, true):
            return (cloud.stampCount, cloud.stampDay)
        case (false, false):
            return (0, nil)
        }
    }
}
