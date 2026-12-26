import Foundation

enum GemKind: Int, CaseIterable, Identifiable {
    case ruby
    case sapphire
    case emerald
    case topaz
    case amethyst
    case amber

    var id: Int { rawValue }

    static func random() -> GemKind {
        allCases.randomElement()!
    }
}

enum GemSpecial: Equatable {
    case none
    case stripeRow
    case stripeCol
    case bomb

    var isStripe: Bool {
        self == .stripeRow || self == .stripeCol
    }

    var symbolName: String {
        switch self {
        case .none: return "diamond.fill"
        case .stripeRow: return "arrow.left.and.right"
        case .stripeCol: return "arrow.up.and.down"
        case .bomb: return "burst.fill"
        }
    }

    var label: String {
        switch self {
        case .none: return ""
        case .stripeRow: return L10n.tr("special.row")
        case .stripeCol: return L10n.tr("special.col")
        case .bomb: return L10n.tr("special.bomb")
        }
    }
}

enum CellObstacle: Equatable {
    case none
    case ice(remaining: Int)
    case stone(remaining: Int)
    case chain

    var blocksSwap: Bool {
        switch self {
        case .stone, .chain: return true
        case .none, .ice: return false
        }
    }

    var isStone: Bool {
        if case .stone = self { return true }
        return false
    }
}

enum SwipeDirection {
    case up, down, left, right

    var offset: (row: Int, col: Int) {
        switch self {
        case .up: return (-1, 0)
        case .down: return (1, 0)
        case .left: return (0, -1)
        case .right: return (0, 1)
        }
    }
}

struct GridPosition: Hashable {
    var row: Int
    var col: Int

    func neighbor(in direction: SwipeDirection) -> GridPosition {
        GridPosition(row: row + direction.offset.row, col: col + direction.offset.col)
    }
}

struct GemTile: Identifiable, Equatable {
    let id: UUID
    var kind: GemKind
    var special: GemSpecial
    var position: GridPosition

    init(
        id: UUID = UUID(),
        kind: GemKind,
        special: GemSpecial = .none,
        position: GridPosition
    ) {
        self.id = id
        self.kind = kind
        self.special = special
        self.position = position
    }
}

struct MatchRun {
    var ids: [UUID]
    var positions: [GridPosition]
    var kind: GemKind
    var isHorizontal: Bool

    var count: Int { ids.count }
}

/// How the board should present after a level load. Testing installs stay `.none`.
enum BoardEntranceKind: Equatable {
    case none
    case full
    case abbreviated
}
