import Foundation

struct AdventureCloudProgress: Equatable, Codable {
    var unlockedLevel: Int
    var clearedLevels: [Int]
    var starsByLevel: [String: Int]
    var seenIntros: [Int]
    var seenOutros: [Int]

    static let empty = AdventureCloudProgress(
        unlockedLevel: 1,
        clearedLevels: [],
        starsByLevel: [:],
        seenIntros: [],
        seenOutros: []
    )

    var hasAnyProgress: Bool {
        unlockedLevel > 1
            || !clearedLevels.isEmpty
            || starsByLevel.values.contains(where: { $0 > 0 })
            || !seenIntros.isEmpty
            || !seenOutros.isEmpty
    }
}

struct InventoryCloudState: Equatable, Codable {
    var lives: Int
    var lifeTimerStart: Double?
    var boosters: [String: Int]
    var infiniteLivesUntil: Double?
    var processedTransactionIDs: [String]
    /// Explicit wall-clock timestamp of the last inventory mutation on the writing device.
    var updatedAt: Double

    static func fresh(now: Date = Date()) -> InventoryCloudState {
        var boosters: [String: Int] = [:]
        for kind in BoosterKind.allCases {
            boosters[kind.rawValue] = BoosterKind.startingCount
        }
        return InventoryCloudState(
            lives: LevelProgressStore.maxLives,
            lifeTimerStart: nil,
            boosters: boosters,
            infiniteLivesUntil: nil,
            processedTransactionIDs: [],
            updatedAt: now.timeIntervalSince1970
        )
    }
}

struct DailyCloudState: Equatable, Codable {
    var clearedDay: String?
    var stars: Int
    var stampCount: Int
    var stampDay: String?

    static let empty = DailyCloudState(
        clearedDay: nil,
        stars: 0,
        stampCount: 0,
        stampDay: nil
    )

    var hasAnyProgress: Bool {
        clearedDay != nil || stars > 0 || stampCount > 0 || stampDay != nil
    }
}

struct SettingsCloudState: Equatable, Codable {
    var language: String
    var musicEnabled: Bool
    var sfxEnabled: Bool
    /// Explicit wall-clock timestamp of the last settings mutation.
    var updatedAt: Double

    static func defaults(now: Date = Date()) -> SettingsCloudState {
        SettingsCloudState(
            language: AppLanguagePreference.preferenceMatchingDevice().rawValue,
            musicEnabled: true,
            sfxEnabled: true,
            updatedAt: now.timeIntervalSince1970
        )
    }
}

struct ProgressCloudSnapshot: Equatable, Codable {
    var schemaVersion: Int
    var adventures: [String: AdventureCloudProgress]
    var inventory: InventoryCloudState
    var daily: DailyCloudState
    var settings: SettingsCloudState

    static func empty(now: Date = Date()) -> ProgressCloudSnapshot {
        ProgressCloudSnapshot(
            schemaVersion: ProgressCloudKeys.currentSchemaVersion,
            adventures: [
                AdventureID.primordial: .empty,
                AdventureID.shadowSea: .empty
            ],
            inventory: .fresh(now: now),
            daily: .empty,
            settings: .defaults(now: now)
        )
    }

    var hasAnyCloudData: Bool {
        if adventures.values.contains(where: \.hasAnyProgress) { return true }
        if daily.hasAnyProgress { return true }
        if !inventory.processedTransactionIDs.isEmpty { return true }
        if inventory.lives != LevelProgressStore.maxLives { return true }
        if inventory.infiniteLivesUntil != nil { return true }
        for kind in BoosterKind.allCases {
            if (inventory.boosters[kind.rawValue] ?? BoosterKind.startingCount) != BoosterKind.startingCount {
                return true
            }
        }
        return false
    }

    func encoded() throws -> Data {
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.sortedKeys]
        return try encoder.encode(self)
    }

    static func decode(from data: Data) -> ProgressCloudSnapshot? {
        try? JSONDecoder().decode(ProgressCloudSnapshot.self, from: data)
    }
}
