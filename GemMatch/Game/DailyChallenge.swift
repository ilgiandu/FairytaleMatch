import Foundation

/// One shared challenge per calendar day (local timezone), seeded so the level is stable.
enum DailyChallenge {
    static let reminderHour = 18

    static func dayKey(for date: Date = Date(), calendar: Calendar = .current) -> String {
        let comps = calendar.dateComponents([.year, .month, .day], from: date)
        return String(format: "%04d-%02d-%02d", comps.year ?? 0, comps.month ?? 0, comps.day ?? 0)
    }

    static func level(for date: Date = Date(), calendar: Calendar = .current) -> LevelDefinition {
        let day = calendar.ordinality(of: .day, in: .year, for: date) ?? 1
        let year = calendar.component(.year, from: date)
        var rng = SeededGenerator(seed: UInt64(year) &* 1_000_003 &+ UInt64(day) &* 97)

        let moves = 24 + Int.random(in: 0...4, using: &rng)
        let kinds = GemKind.allCases
        let kind = kinds[Int.random(in: 0..<kinds.count, using: &rng)]
        let isCollect = Bool.random(using: &rng)
        let goal: LevelGoal = isCollect
            ? .collect(kind: kind, count: 18 + Int.random(in: 0...6, using: &rng))
            : .reachScore(2_200 + Int.random(in: 0...16, using: &rng) * 100)

        let layout = layouts[Int.random(in: 0..<layouts.count, using: &rng)]

        return LevelDefinition(
            id: day,
            adventureId: AdventureID.daily,
            chapterId: 0,
            indexInChapter: 1,
            moves: moves,
            goal: goal,
            boardLayout: layout
        )
    }

    private static let layouts: [BoardLayout] = [
        .corners(),
        .border(kind: .ice),
        .checker(kind: .ice, step: 3),
        .cross(kind: .ice),
        .corners().merging(.checker(kind: .ice, step: 4)),
        .walls(columns: [3], kind: .stone).merging(.corners()),
        .border(kind: .ice).merging(.corners()),
        .checker(kind: .chain, step: 4).merging(.corners(ice: false, chain: true))
    ]
}

/// Deterministic RNG so every player gets the same daily board parameters.
struct SeededGenerator: RandomNumberGenerator {
    private var state: UInt64

    init(seed: UInt64) {
        state = seed == 0 ? 0x9E37_79B9_7F4A_7C15 : seed
    }

    mutating func next() -> UInt64 {
        state &+= 0x9E37_79B9_7F4A_7C15
        var z = state
        z = (z ^ (z >> 30)) &* 0xBF58_476D_1CE4_E5B9
        z = (z ^ (z >> 27)) &* 0x94D0_49BB_1331_11EB
        return z ^ (z >> 31)
    }
}

enum DailyStampReward: Equatable {
    case bomb
    case colorBlast
    case extraMoves
    case crystalWeek

    var boosterSummary: String {
        switch self {
        case .bomb:
            return L10n.tr("daily.stamp.reward_3")
        case .colorBlast:
            return L10n.tr("daily.stamp.reward_5")
        case .extraMoves:
            return L10n.tr("daily.stamp.reward_7")
        case .crystalWeek:
            return L10n.tr("daily.stamp.reward_10")
        }
    }
}

struct DailyStampEvent: Equatable {
    let stampCount: Int
    let reward: DailyStampReward?
}

/// Visual gems unlocked one-by-one by the Daily streak (slot index 1...10).
enum DailyStreakGem: Int, CaseIterable, Identifiable {
    case ruby = 1
    case sapphire
    case emerald
    case topaz
    case amethyst
    case amber
    case aquamarine
    case moonstone
    case roseQuartz
    case primordialCrystal

    var id: Int { rawValue }

    var assetName: String {
        switch self {
        case .ruby: return "GemRuby"
        case .sapphire: return "GemSapphire"
        case .emerald: return "GemEmerald"
        case .topaz: return "GemTopaz"
        case .amethyst: return "GemAmethyst"
        case .amber: return "GemAmber"
        case .aquamarine: return "GemAquamarine"
        case .moonstone: return "GemMoonstone"
        case .roseQuartz: return "GemRoseQuartz"
        case .primordialCrystal: return "GemPrimordialCrystal"
        }
    }

    var title: String {
        switch self {
        case .ruby: return L10n.tr("gem.ruby")
        case .sapphire: return L10n.tr("gem.sapphire")
        case .emerald: return L10n.tr("gem.emerald")
        case .topaz: return L10n.tr("gem.topaz")
        case .amethyst: return L10n.tr("gem.amethyst")
        case .amber: return L10n.tr("gem.amber")
        case .aquamarine: return L10n.tr("gem.aquamarine")
        case .moonstone: return L10n.tr("gem.moonstone")
        case .roseQuartz: return L10n.tr("gem.rose_quartz")
        case .primordialCrystal: return L10n.tr("gem.primordial_crystal")
        }
    }

    static func at(slot: Int) -> DailyStreakGem? {
        DailyStreakGem(rawValue: slot)
    }
}
