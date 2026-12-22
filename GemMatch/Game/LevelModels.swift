import Foundation

enum LevelGoal: Equatable {
    case reachScore(Int)
    case collect(kind: GemKind, count: Int)

    var shortTitle: String {
        switch self {
        case .reachScore(let score):
            return L10n.trf("goal.points_short", score)
        case .collect(let kind, let count):
            return L10n.trf("goal.collect_short", count, kind.displayName)
        }
    }

    var detail: String {
        switch self {
        case .reachScore(let score):
            return L10n.trf("goal.reach_score", score)
        case .collect(let kind, let count):
            return L10n.trf("goal.collect", count, kind.displayName.lowercased())
        }
    }
}

/// Overlay for an 8×8 board. Missing positions = normal random gems.
enum LayoutCell: Equatable {
    case ice
    case stone
    case chain
}

struct BoardLayout: Equatable {
    /// Sparse obstacles keyed by "row,col"
    var cells: [String: LayoutCell]

    static let rows = 8
    static let cols = 8

    init(cells: [String: LayoutCell] = [:]) {
        self.cells = cells
    }

    subscript(row: Int, col: Int) -> LayoutCell? {
        cells["\(row),\(col)"]
    }

    static func key(_ row: Int, _ col: Int) -> String { "\(row),\(col)" }

    // MARK: Pattern builders

    static func corners(ice: Bool = true, chain: Bool = false) -> BoardLayout {
        var cells: [String: LayoutCell] = [:]
        let points = [(0, 0), (0, 7), (7, 0), (7, 7)]
        for (r, c) in points {
            cells[key(r, c)] = chain ? .chain : .ice
        }
        return BoardLayout(cells: cells)
    }

    static func border(kind: LayoutCell, densify: Bool = false) -> BoardLayout {
        var cells: [String: LayoutCell] = [:]
        for i in 0..<8 {
            cells[key(0, i)] = kind
            cells[key(7, i)] = kind
            cells[key(i, 0)] = kind
            cells[key(i, 7)] = kind
        }
        if densify {
            for i in 1..<7 {
                cells[key(1, i)] = kind
                cells[key(6, i)] = kind
            }
        }
        return BoardLayout(cells: cells)
    }

    static func checker(kind: LayoutCell, step: Int = 2) -> BoardLayout {
        var cells: [String: LayoutCell] = [:]
        for r in 0..<8 {
            for c in 0..<8 where (r + c) % step == 0 {
                cells[key(r, c)] = kind
            }
        }
        return BoardLayout(cells: cells)
    }

    static func cross(kind: LayoutCell) -> BoardLayout {
        var cells: [String: LayoutCell] = [:]
        for i in 0..<8 {
            cells[key(3, i)] = kind
            cells[key(4, i)] = kind
            cells[key(i, 3)] = kind
            cells[key(i, 4)] = kind
        }
        return BoardLayout(cells: cells)
    }

    static func walls(columns: [Int], kind: LayoutCell = .stone) -> BoardLayout {
        var cells: [String: LayoutCell] = [:]
        for c in columns {
            for r in 0..<8 {
                cells[key(r, c)] = kind
            }
        }
        return BoardLayout(cells: cells)
    }

    static func mixed(icePositions: [(Int, Int)], stonePositions: [(Int, Int)], chainPositions: [(Int, Int)]) -> BoardLayout {
        var cells: [String: LayoutCell] = [:]
        for (r, c) in icePositions { cells[key(r, c)] = .ice }
        for (r, c) in stonePositions { cells[key(r, c)] = .stone }
        for (r, c) in chainPositions { cells[key(r, c)] = .chain }
        return BoardLayout(cells: cells)
    }

    func merging(_ other: BoardLayout) -> BoardLayout {
        var merged = cells
        for (k, v) in other.cells {
            merged[k] = v
        }
        return BoardLayout(cells: merged)
    }

    var containsIce: Bool { cells.values.contains(.ice) }
    var containsStone: Bool { cells.values.contains(.stone) }
    var containsChain: Bool { cells.values.contains(.chain) }
}

struct LevelDefinition: Identifiable, Equatable {
    let id: Int
    let adventureId: String
    let chapterId: Int
    let indexInChapter: Int
    let moves: Int
    let goal: LevelGoal
    let boardLayout: BoardLayout?

    var title: String {
        if adventureId == AdventureID.daily {
            return L10n.tr("daily.level.title")
        }
        if adventureId == AdventureID.shadowSea {
            return L10n.tr("shadow.level.\(id).title")
        }
        return L10n.tr("level.\(id).title")
    }

    var hint: String {
        if adventureId == AdventureID.daily {
            return L10n.tr("daily.level.hint")
        }
        if adventureId == AdventureID.shadowSea {
            return L10n.tr("shadow.chapter.\(chapterId).hint")
        }
        return L10n.tr("level.\(id).hint")
    }

    var displayTitle: String { "\(indexInChapter). \(title)" }
}

struct ChapterDefinition: Identifiable, Equatable {
    let id: Int
    let adventureId: String
    let levels: [LevelDefinition]

    private var keyPrefix: String {
        adventureId == AdventureID.shadowSea ? "shadow." : ""
    }

    var title: String { L10n.tr("\(keyPrefix)chapter.\(id).title") }
    var subtitle: String { L10n.tr("\(keyPrefix)chapter.\(id).subtitle") }
    var introStory: String { L10n.tr("\(keyPrefix)chapter.\(id).intro") }
    var outroStory: String { L10n.tr("\(keyPrefix)chapter.\(id).outro") }
}

enum LevelCatalog {
    /// Primordial campaign (backward-compatible default).
    static let chapters: [ChapterDefinition] = primordialChapters

    static var all: [LevelDefinition] {
        chapters.flatMap(\.levels)
    }

    static func chapters(for adventureID: String) -> [ChapterDefinition] {
        switch adventureID {
        case AdventureID.shadowSea:
            return shadowSeaChapters
        default:
            return primordialChapters
        }
    }

    static func all(for adventureID: String) -> [LevelDefinition] {
        chapters(for: adventureID).flatMap(\.levels)
    }

    static func chapter(id: Int, adventureID: String) -> ChapterDefinition? {
        chapters(for: adventureID).first { $0.id == id }
    }

    static func chapter(id: Int) -> ChapterDefinition? {
        chapter(id: id, adventureID: AdventureID.primordial)
    }

    static func level(id: Int, adventureID: String) -> LevelDefinition? {
        all(for: adventureID).first { $0.id == id }
    }

    static func level(id: Int) -> LevelDefinition? {
        level(id: id, adventureID: AdventureID.primordial)
    }

    static func chapter(containingLevelID id: Int, adventureID: String) -> ChapterDefinition? {
        chapters(for: adventureID).first { chapter in chapter.levels.contains { $0.id == id } }
    }

    static func chapter(containingLevelID id: Int) -> ChapterDefinition? {
        chapter(containingLevelID: id, adventureID: AdventureID.primordial)
    }

    // MARK: - Build helpers

    private static func makeLevel(
        adventureId: String,
        globalId: Int,
        chapterId: Int,
        index: Int,
        moves: Int,
        goal: LevelGoal,
        layout: BoardLayout? = nil
    ) -> LevelDefinition {
        LevelDefinition(
            id: globalId,
            adventureId: adventureId,
            chapterId: chapterId,
            indexInChapter: index,
            moves: moves,
            goal: goal,
            boardLayout: layout
        )
    }

    // MARK: - Primordial (story 1)

    private static let primordialChapters: [ChapterDefinition] = [
        primordialChapter1(),
        primordialChapter2(),
        primordialChapter3(),
        primordialChapter4(),
        primordialChapter5()
    ]

    private static func primordialChapter1() -> ChapterDefinition {
        let adventure = AdventureID.primordial
        let id = 1
        let levels: [LevelDefinition] = [
            makeLevel(adventureId: adventure, globalId: 1, chapterId: id, index: 1, moves: 30, goal: .reachScore(1_200)),
            makeLevel(adventureId: adventure, globalId: 2, chapterId: id, index: 2, moves: 28, goal: .collect(kind: .ruby, count: 18)),
            makeLevel(adventureId: adventure, globalId: 3, chapterId: id, index: 3, moves: 26, goal: .reachScore(2_200)),
            makeLevel(adventureId: adventure, globalId: 4, chapterId: id, index: 4, moves: 25, goal: .collect(kind: .sapphire, count: 22)),
            makeLevel(adventureId: adventure, globalId: 5, chapterId: id, index: 5, moves: 24, goal: .reachScore(3_000)),
            makeLevel(adventureId: adventure, globalId: 6, chapterId: id, index: 6, moves: 23, goal: .collect(kind: .emerald, count: 26)),
            makeLevel(adventureId: adventure, globalId: 7, chapterId: id, index: 7, moves: 22, goal: .reachScore(3_800)),
            makeLevel(adventureId: adventure, globalId: 8, chapterId: id, index: 8, moves: 21, goal: .collect(kind: .amber, count: 30)),
            makeLevel(adventureId: adventure, globalId: 9, chapterId: id, index: 9, moves: 20, goal: .reachScore(4_600)),
            makeLevel(adventureId: adventure, globalId: 10, chapterId: id, index: 10, moves: 18, goal: .collect(kind: .amethyst, count: 34))
        ]
        return ChapterDefinition(id: id, adventureId: adventure, levels: levels)
    }

    private static func primordialChapter2() -> ChapterDefinition {
        let adventure = AdventureID.primordial
        let id = 2
        let base = 10
        let levels: [LevelDefinition] = [
            makeLevel(adventureId: adventure, globalId: base + 1, chapterId: id, index: 1, moves: 30, goal: .reachScore(1_500), layout: .corners()),
            makeLevel(adventureId: adventure, globalId: base + 2, chapterId: id, index: 2, moves: 28, goal: .collect(kind: .sapphire, count: 18), layout: .border(kind: .ice)),
            makeLevel(adventureId: adventure, globalId: base + 3, chapterId: id, index: 3, moves: 28, goal: .reachScore(2_200), layout: .checker(kind: .ice, step: 3)),
            makeLevel(adventureId: adventure, globalId: base + 4, chapterId: id, index: 4, moves: 26, goal: .collect(kind: .ruby, count: 22), layout: .cross(kind: .ice)),
            makeLevel(adventureId: adventure, globalId: base + 5, chapterId: id, index: 5, moves: 26, goal: .reachScore(2_800), layout: .border(kind: .ice, densify: true)),
            makeLevel(adventureId: adventure, globalId: base + 6, chapterId: id, index: 6, moves: 25, goal: .collect(kind: .sapphire, count: 26), layout: .checker(kind: .ice, step: 3)),
            makeLevel(adventureId: adventure, globalId: base + 7, chapterId: id, index: 7, moves: 24, goal: .reachScore(3_400), layout: .cross(kind: .ice).merging(.corners())),
            makeLevel(adventureId: adventure, globalId: base + 8, chapterId: id, index: 8, moves: 24, goal: .collect(kind: .topaz, count: 24), layout: .border(kind: .ice, densify: true)),
            makeLevel(adventureId: adventure, globalId: base + 9, chapterId: id, index: 9, moves: 22, goal: .reachScore(3_800), layout: .checker(kind: .ice, step: 2)),
            makeLevel(adventureId: adventure, globalId: base + 10, chapterId: id, index: 10, moves: 22, goal: .collect(kind: .sapphire, count: 30), layout: .checker(kind: .ice, step: 2).merging(.corners()))
        ]
        return ChapterDefinition(id: id, adventureId: adventure, levels: levels)
    }

    private static func primordialChapter3() -> ChapterDefinition {
        let adventure = AdventureID.primordial
        let id = 3
        let base = 20
        let levels: [LevelDefinition] = [
            makeLevel(adventureId: adventure, globalId: base + 1, chapterId: id, index: 1, moves: 30, goal: .reachScore(1_800), layout: .walls(columns: [3], kind: .stone)),
            makeLevel(adventureId: adventure, globalId: base + 2, chapterId: id, index: 2, moves: 28, goal: .collect(kind: .emerald, count: 20), layout: .walls(columns: [2, 5], kind: .stone)),
            makeLevel(adventureId: adventure, globalId: base + 3, chapterId: id, index: 3, moves: 28, goal: .reachScore(2_400), layout: .cross(kind: .stone).merging(.corners())),
            makeLevel(adventureId: adventure, globalId: base + 4, chapterId: id, index: 4, moves: 26, goal: .collect(kind: .emerald, count: 24), layout: .walls(columns: [1, 6], kind: .stone).merging(.corners())),
            makeLevel(adventureId: adventure, globalId: base + 5, chapterId: id, index: 5, moves: 26, goal: .reachScore(3_000), layout: .walls(columns: [2, 5], kind: .stone).merging(.border(kind: .ice))),
            makeLevel(adventureId: adventure, globalId: base + 6, chapterId: id, index: 6, moves: 25, goal: .collect(kind: .amber, count: 24), layout: .checker(kind: .ice, step: 3).merging(.walls(columns: [4], kind: .stone))),
            makeLevel(adventureId: adventure, globalId: base + 7, chapterId: id, index: 7, moves: 24, goal: .reachScore(3_400), layout: .border(kind: .stone).merging(.corners(ice: true))),
            makeLevel(adventureId: adventure, globalId: base + 8, chapterId: id, index: 8, moves: 24, goal: .collect(kind: .topaz, count: 26), layout: .cross(kind: .stone).merging(.checker(kind: .ice, step: 3))),
            makeLevel(adventureId: adventure, globalId: base + 9, chapterId: id, index: 9, moves: 22, goal: .reachScore(3_800), layout: .walls(columns: [2, 4, 6], kind: .stone).merging(.corners())),
            makeLevel(adventureId: adventure, globalId: base + 10, chapterId: id, index: 10, moves: 22, goal: .collect(kind: .emerald, count: 28), layout: .cross(kind: .stone).merging(.walls(columns: [1, 6], kind: .stone)).merging(.corners()))
        ]
        return ChapterDefinition(id: id, adventureId: adventure, levels: levels)
    }

    private static func primordialChapter4() -> ChapterDefinition {
        let adventure = AdventureID.primordial
        let id = 4
        let base = 30
        let centerChains: [(Int, Int)] = [(3, 3), (3, 4), (4, 3), (4, 4)]
        let levels: [LevelDefinition] = [
            makeLevel(adventureId: adventure, globalId: base + 1, chapterId: id, index: 1, moves: 28, goal: .reachScore(2_000), layout: .mixed(icePositions: [], stonePositions: [], chainPositions: centerChains)),
            makeLevel(adventureId: adventure, globalId: base + 2, chapterId: id, index: 2, moves: 28, goal: .collect(kind: .amethyst, count: 20), layout: .border(kind: .ice).merging(.mixed(icePositions: [], stonePositions: [], chainPositions: centerChains))),
            makeLevel(adventureId: adventure, globalId: base + 3, chapterId: id, index: 3, moves: 26, goal: .reachScore(2_600), layout: .checker(kind: .chain, step: 3)),
            makeLevel(adventureId: adventure, globalId: base + 4, chapterId: id, index: 4, moves: 26, goal: .collect(kind: .ruby, count: 22), layout: .walls(columns: [4], kind: .stone).merging(.corners()).merging(.mixed(icePositions: [], stonePositions: [], chainPositions: [(2, 2), (5, 5)]))),
            makeLevel(adventureId: adventure, globalId: base + 5, chapterId: id, index: 5, moves: 25, goal: .reachScore(3_000), layout: .walls(columns: [2, 5], kind: .stone).merging(.mixed(icePositions: [], stonePositions: [], chainPositions: centerChains))),
            makeLevel(adventureId: adventure, globalId: base + 6, chapterId: id, index: 6, moves: 24, goal: .collect(kind: .amethyst, count: 26), layout: .checker(kind: .chain, step: 3).merging(.corners())),
            makeLevel(adventureId: adventure, globalId: base + 7, chapterId: id, index: 7, moves: 24, goal: .reachScore(3_400), layout: .walls(columns: [3], kind: .stone).merging(.border(kind: .ice)).merging(.mixed(icePositions: [], stonePositions: [], chainPositions: [(3, 3), (4, 4)]))),
            makeLevel(adventureId: adventure, globalId: base + 8, chapterId: id, index: 8, moves: 23, goal: .collect(kind: .topaz, count: 26), layout: .cross(kind: .chain).merging(.walls(columns: [0, 7], kind: .stone))),
            makeLevel(adventureId: adventure, globalId: base + 9, chapterId: id, index: 9, moves: 22, goal: .reachScore(3_800), layout: .checker(kind: .chain, step: 3).merging(.cross(kind: .stone)).merging(.corners())),
            makeLevel(adventureId: adventure, globalId: base + 10, chapterId: id, index: 10, moves: 22, goal: .collect(kind: .amethyst, count: 30), layout: .checker(kind: .chain, step: 3).merging(.walls(columns: [3, 4], kind: .stone)).merging(.corners()))
        ]
        return ChapterDefinition(id: id, adventureId: adventure, levels: levels)
    }

    private static func primordialChapter5() -> ChapterDefinition {
        let adventure = AdventureID.primordial
        let id = 5
        let base = 40
        let levels: [LevelDefinition] = [
            makeLevel(adventureId: adventure, globalId: base + 1, chapterId: id, index: 1, moves: 28, goal: .reachScore(2_400), layout: .corners().merging(.mixed(icePositions: [], stonePositions: [(3, 3), (4, 4)], chainPositions: [(2, 5), (5, 2)]))),
            makeLevel(adventureId: adventure, globalId: base + 2, chapterId: id, index: 2, moves: 26, goal: .collect(kind: .ruby, count: 22), layout: .cross(kind: .stone).merging(.corners())),
            makeLevel(adventureId: adventure, globalId: base + 3, chapterId: id, index: 3, moves: 26, goal: .reachScore(3_000), layout: .checker(kind: .ice, step: 3).merging(.mixed(icePositions: [], stonePositions: [], chainPositions: [(3, 3), (3, 4), (4, 3), (4, 4)]))),
            makeLevel(adventureId: adventure, globalId: base + 4, chapterId: id, index: 4, moves: 25, goal: .collect(kind: .sapphire, count: 26), layout: .walls(columns: [2, 5], kind: .stone).merging(.checker(kind: .chain, step: 3))),
            makeLevel(adventureId: adventure, globalId: base + 5, chapterId: id, index: 5, moves: 24, goal: .reachScore(3_400), layout: .border(kind: .ice).merging(.cross(kind: .stone))),
            makeLevel(adventureId: adventure, globalId: base + 6, chapterId: id, index: 6, moves: 24, goal: .collect(kind: .amber, count: 26), layout: .walls(columns: [2, 5], kind: .stone).merging(.corners(ice: false, chain: true))),
            makeLevel(adventureId: adventure, globalId: base + 7, chapterId: id, index: 7, moves: 23, goal: .reachScore(3_800), layout: .checker(kind: .chain, step: 3).merging(.border(kind: .ice))),
            makeLevel(adventureId: adventure, globalId: base + 8, chapterId: id, index: 8, moves: 22, goal: .collect(kind: .emerald, count: 28), layout: .cross(kind: .stone).merging(.checker(kind: .ice, step: 3)).merging(.mixed(icePositions: [], stonePositions: [], chainPositions: [(1, 1), (6, 6)]))),
            makeLevel(adventureId: adventure, globalId: base + 9, chapterId: id, index: 9, moves: 22, goal: .reachScore(4_200), layout: .walls(columns: [3, 4], kind: .stone).merging(.cross(kind: .chain)).merging(.corners())),
            makeLevel(adventureId: adventure, globalId: base + 10, chapterId: id, index: 10, moves: 20, goal: .collect(kind: .amethyst, count: 32), layout: .checker(kind: .chain, step: 3).merging(.walls(columns: [2, 5], kind: .stone)).merging(.border(kind: .ice)))
        ]
        return ChapterDefinition(id: id, adventureId: adventure, levels: levels)
    }

    // MARK: - Shadow Sea (story 2)

    /// Same pedagogical arc as Primordial (warmup → foam → coral → tentacle → mix),
    /// but shifted up one notch: the player already finished story 1, so Ch1 is not
    /// a brand-new tutorial — yet it must NOT start at Primordial finale density.
    private static let shadowSeaChapters: [ChapterDefinition] = [
        shadowSeaChapter1(),
        shadowSeaChapter2(),
        shadowSeaChapter3(),
        shadowSeaChapter4(),
        shadowSeaChapter5()
    ]

    /// Warmup + light foam intro. Empty boards first, foam from L5.
    private static func shadowSeaChapter1() -> ChapterDefinition {
        let adventure = AdventureID.shadowSea
        let id = 1
        let levels: [LevelDefinition] = [
            makeLevel(adventureId: adventure, globalId: 1, chapterId: id, index: 1, moves: 28, goal: .reachScore(1_600)),
            makeLevel(adventureId: adventure, globalId: 2, chapterId: id, index: 2, moves: 27, goal: .collect(kind: .ruby, count: 18)),
            makeLevel(adventureId: adventure, globalId: 3, chapterId: id, index: 3, moves: 26, goal: .reachScore(2_200)),
            makeLevel(adventureId: adventure, globalId: 4, chapterId: id, index: 4, moves: 26, goal: .collect(kind: .sapphire, count: 20)),
            makeLevel(adventureId: adventure, globalId: 5, chapterId: id, index: 5, moves: 25, goal: .reachScore(2_600), layout: .corners()),
            makeLevel(adventureId: adventure, globalId: 6, chapterId: id, index: 6, moves: 25, goal: .collect(kind: .emerald, count: 22), layout: .border(kind: .ice)),
            makeLevel(adventureId: adventure, globalId: 7, chapterId: id, index: 7, moves: 24, goal: .reachScore(3_000), layout: .checker(kind: .ice, step: 3)),
            makeLevel(adventureId: adventure, globalId: 8, chapterId: id, index: 8, moves: 24, goal: .collect(kind: .topaz, count: 24), layout: .cross(kind: .ice)),
            makeLevel(adventureId: adventure, globalId: 9, chapterId: id, index: 9, moves: 23, goal: .reachScore(3_400), layout: .border(kind: .ice, densify: true)),
            makeLevel(adventureId: adventure, globalId: 10, chapterId: id, index: 10, moves: 22, goal: .collect(kind: .amethyst, count: 26), layout: .checker(kind: .ice, step: 3).merging(.corners()))
        ]
        return ChapterDefinition(id: id, adventureId: adventure, levels: levels)
    }

    /// Foam (schiuma) focus — parallel to Primordial Ch2 ice, slightly firmer targets.
    private static func shadowSeaChapter2() -> ChapterDefinition {
        let adventure = AdventureID.shadowSea
        let id = 2
        let base = 10
        let levels: [LevelDefinition] = [
            makeLevel(adventureId: adventure, globalId: base + 1, chapterId: id, index: 1, moves: 28, goal: .reachScore(1_800), layout: .corners()),
            makeLevel(adventureId: adventure, globalId: base + 2, chapterId: id, index: 2, moves: 27, goal: .collect(kind: .sapphire, count: 20), layout: .border(kind: .ice)),
            makeLevel(adventureId: adventure, globalId: base + 3, chapterId: id, index: 3, moves: 26, goal: .reachScore(2_400), layout: .checker(kind: .ice, step: 3)),
            makeLevel(adventureId: adventure, globalId: base + 4, chapterId: id, index: 4, moves: 26, goal: .collect(kind: .ruby, count: 22), layout: .cross(kind: .ice)),
            makeLevel(adventureId: adventure, globalId: base + 5, chapterId: id, index: 5, moves: 25, goal: .reachScore(2_900), layout: .border(kind: .ice, densify: true)),
            makeLevel(adventureId: adventure, globalId: base + 6, chapterId: id, index: 6, moves: 25, goal: .collect(kind: .amber, count: 24), layout: .checker(kind: .ice, step: 3).merging(.corners())),
            makeLevel(adventureId: adventure, globalId: base + 7, chapterId: id, index: 7, moves: 24, goal: .reachScore(3_400), layout: .cross(kind: .ice).merging(.corners())),
            makeLevel(adventureId: adventure, globalId: base + 8, chapterId: id, index: 8, moves: 23, goal: .collect(kind: .topaz, count: 26), layout: .border(kind: .ice, densify: true).merging(.corners())),
            makeLevel(adventureId: adventure, globalId: base + 9, chapterId: id, index: 9, moves: 22, goal: .reachScore(3_800), layout: .checker(kind: .ice, step: 2)),
            makeLevel(adventureId: adventure, globalId: base + 10, chapterId: id, index: 10, moves: 22, goal: .collect(kind: .sapphire, count: 28), layout: .checker(kind: .ice, step: 2).merging(.corners()))
        ]
        return ChapterDefinition(id: id, adventureId: adventure, levels: levels)
    }

    /// Coral (pietra marina) + foam mixes — parallel to Primordial Ch3 stone.
    private static func shadowSeaChapter3() -> ChapterDefinition {
        let adventure = AdventureID.shadowSea
        let id = 3
        let base = 20
        let levels: [LevelDefinition] = [
            makeLevel(adventureId: adventure, globalId: base + 1, chapterId: id, index: 1, moves: 28, goal: .reachScore(2_000), layout: .walls(columns: [3], kind: .stone)),
            makeLevel(adventureId: adventure, globalId: base + 2, chapterId: id, index: 2, moves: 27, goal: .collect(kind: .emerald, count: 20), layout: .walls(columns: [2, 5], kind: .stone)),
            makeLevel(adventureId: adventure, globalId: base + 3, chapterId: id, index: 3, moves: 26, goal: .reachScore(2_600), layout: .cross(kind: .stone).merging(.corners())),
            makeLevel(adventureId: adventure, globalId: base + 4, chapterId: id, index: 4, moves: 26, goal: .collect(kind: .emerald, count: 24), layout: .walls(columns: [1, 6], kind: .stone).merging(.corners())),
            makeLevel(adventureId: adventure, globalId: base + 5, chapterId: id, index: 5, moves: 25, goal: .reachScore(3_100), layout: .walls(columns: [2, 5], kind: .stone).merging(.border(kind: .ice))),
            makeLevel(adventureId: adventure, globalId: base + 6, chapterId: id, index: 6, moves: 24, goal: .collect(kind: .amber, count: 24), layout: .checker(kind: .ice, step: 3).merging(.walls(columns: [4], kind: .stone))),
            makeLevel(adventureId: adventure, globalId: base + 7, chapterId: id, index: 7, moves: 24, goal: .reachScore(3_500), layout: .border(kind: .stone).merging(.corners(ice: true))),
            makeLevel(adventureId: adventure, globalId: base + 8, chapterId: id, index: 8, moves: 23, goal: .collect(kind: .topaz, count: 26), layout: .cross(kind: .stone).merging(.checker(kind: .ice, step: 3))),
            makeLevel(adventureId: adventure, globalId: base + 9, chapterId: id, index: 9, moves: 22, goal: .reachScore(3_900), layout: .walls(columns: [2, 4, 6], kind: .stone).merging(.corners())),
            makeLevel(adventureId: adventure, globalId: base + 10, chapterId: id, index: 10, moves: 22, goal: .collect(kind: .emerald, count: 28), layout: .cross(kind: .stone).merging(.walls(columns: [1, 6], kind: .stone)).merging(.corners()))
        ]
        return ChapterDefinition(id: id, adventureId: adventure, levels: levels)
    }

    /// Tentacles (catene marine) + mixes — parallel to Primordial Ch4 chain.
    private static func shadowSeaChapter4() -> ChapterDefinition {
        let adventure = AdventureID.shadowSea
        let id = 4
        let base = 30
        let centerChains: [(Int, Int)] = [(3, 3), (3, 4), (4, 3), (4, 4)]
        let levels: [LevelDefinition] = [
            makeLevel(adventureId: adventure, globalId: base + 1, chapterId: id, index: 1, moves: 28, goal: .reachScore(2_200), layout: .mixed(icePositions: [], stonePositions: [], chainPositions: centerChains)),
            makeLevel(adventureId: adventure, globalId: base + 2, chapterId: id, index: 2, moves: 27, goal: .collect(kind: .amethyst, count: 20), layout: .border(kind: .ice).merging(.mixed(icePositions: [], stonePositions: [], chainPositions: centerChains))),
            makeLevel(adventureId: adventure, globalId: base + 3, chapterId: id, index: 3, moves: 26, goal: .reachScore(2_800), layout: .checker(kind: .chain, step: 3)),
            makeLevel(adventureId: adventure, globalId: base + 4, chapterId: id, index: 4, moves: 25, goal: .collect(kind: .ruby, count: 22), layout: .walls(columns: [4], kind: .stone).merging(.corners()).merging(.mixed(icePositions: [], stonePositions: [], chainPositions: [(2, 2), (5, 5)]))),
            makeLevel(adventureId: adventure, globalId: base + 5, chapterId: id, index: 5, moves: 25, goal: .reachScore(3_200), layout: .walls(columns: [2, 5], kind: .stone).merging(.mixed(icePositions: [], stonePositions: [], chainPositions: centerChains))),
            makeLevel(adventureId: adventure, globalId: base + 6, chapterId: id, index: 6, moves: 24, goal: .collect(kind: .amethyst, count: 24), layout: .checker(kind: .chain, step: 3).merging(.corners())),
            makeLevel(adventureId: adventure, globalId: base + 7, chapterId: id, index: 7, moves: 23, goal: .reachScore(3_600), layout: .walls(columns: [3], kind: .stone).merging(.border(kind: .ice)).merging(.mixed(icePositions: [], stonePositions: [], chainPositions: [(3, 3), (4, 4)]))),
            makeLevel(adventureId: adventure, globalId: base + 8, chapterId: id, index: 8, moves: 23, goal: .collect(kind: .topaz, count: 26), layout: .cross(kind: .chain).merging(.walls(columns: [0, 7], kind: .stone))),
            makeLevel(adventureId: adventure, globalId: base + 9, chapterId: id, index: 9, moves: 22, goal: .reachScore(4_000), layout: .checker(kind: .chain, step: 3).merging(.cross(kind: .stone)).merging(.corners())),
            makeLevel(adventureId: adventure, globalId: base + 10, chapterId: id, index: 10, moves: 21, goal: .collect(kind: .amethyst, count: 28), layout: .checker(kind: .chain, step: 3).merging(.walls(columns: [3, 4], kind: .stone)).merging(.corners()))
        ]
        return ChapterDefinition(id: id, adventureId: adventure, levels: levels)
    }

    /// Full mix finale vs Hooky — approaches Primordial late-game, not beyond it.
    private static func shadowSeaChapter5() -> ChapterDefinition {
        let adventure = AdventureID.shadowSea
        let id = 5
        let base = 40
        let levels: [LevelDefinition] = [
            makeLevel(adventureId: adventure, globalId: base + 1, chapterId: id, index: 1, moves: 27, goal: .reachScore(2_500), layout: .corners().merging(.mixed(icePositions: [], stonePositions: [(3, 3), (4, 4)], chainPositions: [(2, 5), (5, 2)]))),
            makeLevel(adventureId: adventure, globalId: base + 2, chapterId: id, index: 2, moves: 26, goal: .collect(kind: .ruby, count: 22), layout: .cross(kind: .stone).merging(.corners())),
            makeLevel(adventureId: adventure, globalId: base + 3, chapterId: id, index: 3, moves: 25, goal: .reachScore(3_100), layout: .checker(kind: .ice, step: 3).merging(.mixed(icePositions: [], stonePositions: [], chainPositions: [(3, 3), (3, 4), (4, 3), (4, 4)]))),
            makeLevel(adventureId: adventure, globalId: base + 4, chapterId: id, index: 4, moves: 25, goal: .collect(kind: .sapphire, count: 24), layout: .walls(columns: [2, 5], kind: .stone).merging(.checker(kind: .chain, step: 3))),
            makeLevel(adventureId: adventure, globalId: base + 5, chapterId: id, index: 5, moves: 24, goal: .reachScore(3_500), layout: .border(kind: .ice).merging(.cross(kind: .stone))),
            makeLevel(adventureId: adventure, globalId: base + 6, chapterId: id, index: 6, moves: 24, goal: .collect(kind: .amber, count: 26), layout: .walls(columns: [2, 5], kind: .stone).merging(.corners(ice: false, chain: true))),
            makeLevel(adventureId: adventure, globalId: base + 7, chapterId: id, index: 7, moves: 23, goal: .reachScore(3_900), layout: .checker(kind: .chain, step: 3).merging(.border(kind: .ice))),
            makeLevel(adventureId: adventure, globalId: base + 8, chapterId: id, index: 8, moves: 22, goal: .collect(kind: .emerald, count: 28), layout: .cross(kind: .stone).merging(.checker(kind: .ice, step: 3)).merging(.mixed(icePositions: [], stonePositions: [], chainPositions: [(1, 1), (6, 6)]))),
            makeLevel(adventureId: adventure, globalId: base + 9, chapterId: id, index: 9, moves: 21, goal: .reachScore(4_300), layout: .walls(columns: [3, 4], kind: .stone).merging(.cross(kind: .chain)).merging(.corners())),
            makeLevel(adventureId: adventure, globalId: base + 10, chapterId: id, index: 10, moves: 20, goal: .collect(kind: .amethyst, count: 30), layout: .checker(kind: .chain, step: 3).merging(.walls(columns: [2, 5], kind: .stone)).merging(.border(kind: .ice)))
        ]
        return ChapterDefinition(id: id, adventureId: adventure, levels: levels)
    }
}

extension GemKind {
    var displayName: String {
        displayName(theme: BoardThemeContext.current)
    }

    func displayName(theme: BoardTheme) -> String {
        switch theme {
        case .gems:
            switch self {
            case .ruby: return L10n.tr("gem.ruby")
            case .sapphire: return L10n.tr("gem.sapphire")
            case .emerald: return L10n.tr("gem.emerald")
            case .topaz: return L10n.tr("gem.topaz")
            case .amethyst: return L10n.tr("gem.amethyst")
            case .amber: return L10n.tr("gem.amber")
            }
        case .marineRelics:
            switch self {
            case .ruby: return L10n.tr("relic.shell")
            case .sapphire: return L10n.tr("relic.pearl")
            case .emerald: return L10n.tr("relic.anchor")
            case .topaz: return L10n.tr("relic.starfish")
            case .amethyst: return L10n.tr("relic.helm")
            case .amber: return L10n.tr("relic.compass")
            }
        }
    }

    func symbolName(theme: BoardTheme) -> String {
        switch theme {
        case .gems:
            return "diamond.fill"
        case .marineRelics:
            // Fallback SF Symbols; marine tiles prefer `relicAssetName`.
            switch self {
            case .ruby: return "seal.fill"
            case .sapphire: return "circle.circle.fill"
            case .emerald: return "anchor"
            case .topaz: return "star.fill"
            case .amethyst: return "flashlight.on.fill"
            case .amber: return "location.north.fill"
            }
        }
    }

    /// Illustrated Primordial tokens.
    var gemAssetName: String {
        switch self {
        case .ruby: return "GemRuby"
        case .sapphire: return "GemSapphire"
        case .emerald: return "GemEmerald"
        case .topaz: return "GemTopaz"
        case .amethyst: return "GemAmethyst"
        case .amber: return "GemAmber"
        }
    }

    /// Fully iced (remaining > 1) or thawing (remaining <= 1) Primordial tokens.
    func icedGemAssetName(remaining: Int) -> String {
        let state = remaining <= 1 ? "IcedThaw" : "Iced"
        return "Gem\(gemAssetSuffix)\(state)"
    }

    /// Chained Primordial token — gem remains readable, chains tinted to that color family.
    var chainedGemAssetName: String {
        "ObstacleChain\(gemAssetSuffix)"
    }

    var stripeRowAssetName: String {
        "GemStripeRow\(gemAssetSuffix)"
    }

    var stripeColAssetName: String {
        "GemStripeCol\(gemAssetSuffix)"
    }

    private var gemAssetSuffix: String {
        switch self {
        case .ruby: return "Ruby"
        case .sapphire: return "Sapphire"
        case .emerald: return "Emerald"
        case .topaz: return "Topaz"
        case .amethyst: return "Amethyst"
        case .amber: return "Amber"
        }
    }

    /// Custom artwork for Mare d'Ombra board tokens.
    var relicAssetName: String {
        "Relic\(relicAssetSuffix)"
    }

    /// Foam-covered (remaining > 1) or thinning foam (remaining <= 1).
    func foamedRelicAssetName(remaining: Int) -> String {
        let state = remaining <= 1 ? "FoamThaw" : "Foam"
        return "Relic\(relicAssetSuffix)\(state)"
    }

    /// Tentacle-locked relic — token stays readable under the wrap.
    var tentacledRelicAssetName: String {
        "Relic\(relicAssetSuffix)Tentacle"
    }

    var relicStripeRowAssetName: String {
        "RelicStripeRow\(relicAssetSuffix)"
    }

    var relicStripeColAssetName: String {
        "RelicStripeCol\(relicAssetSuffix)"
    }

    private var relicAssetSuffix: String {
        switch self {
        case .ruby: return "Shell"
        case .sapphire: return "Pearl"
        case .emerald: return "Anchor"
        case .topaz: return "Starfish"
        case .amethyst: return "Helm"
        case .amber: return "Compass"
        }
    }

    func tokenAssetName(theme: BoardTheme) -> String {
        switch theme {
        case .gems: return gemAssetName
        case .marineRelics: return relicAssetName
        }
    }
}

/// Mutable play-session theme for non-SwiftUI game code (goals, messages).
enum BoardThemeContext {
    static var current: BoardTheme = .gems
}

#if canImport(SwiftUI)
import SwiftUI

private struct BoardThemeKey: EnvironmentKey {
    static let defaultValue: BoardTheme = .gems
}

extension EnvironmentValues {
    var boardTheme: BoardTheme {
        get { self[BoardThemeKey.self] }
        set { self[BoardThemeKey.self] = newValue }
    }
}

extension GemKind {
    var swatchColor: Color {
        swatchColor(theme: BoardThemeContext.current)
    }

    func swatchColor(theme: BoardTheme) -> Color {
        switch theme {
        case .gems:
            switch self {
            case .ruby: return Color(red: 0.95, green: 0.25, blue: 0.35)
            case .sapphire: return Color(red: 0.25, green: 0.55, blue: 1.0)
            case .emerald: return Color(red: 0.2, green: 0.8, blue: 0.4)
            case .topaz: return Color(red: 1.0, green: 0.82, blue: 0.2)
            case .amethyst: return Color(red: 0.7, green: 0.35, blue: 0.95)
            case .amber: return Color(red: 1.0, green: 0.55, blue: 0.2)
            }
        case .marineRelics:
            switch self {
            case .ruby: return Color(red: 0.95, green: 0.55, blue: 0.45)
            case .sapphire: return Color(red: 0.85, green: 0.92, blue: 1.0)
            case .emerald: return Color(red: 0.15, green: 0.72, blue: 0.68)
            case .topaz: return Color(red: 1.0, green: 0.7, blue: 0.35)
            case .amethyst: return Color(red: 0.45, green: 0.55, blue: 0.95)
            case .amber: return Color(red: 0.55, green: 0.75, blue: 0.85)
            }
        }
    }
}
#endif
