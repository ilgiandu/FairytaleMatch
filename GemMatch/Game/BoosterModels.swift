import Foundation

enum BoosterKind: String, CaseIterable, Identifiable {
    case extraMoves
    case bombPack
    case colorBlast

    var id: String { rawValue }

    var title: String {
        switch self {
        case .extraMoves: return L10n.tr("booster.extraMoves.title")
        case .bombPack: return L10n.tr("booster.bombPack.title")
        case .colorBlast: return L10n.tr("booster.colorBlast.title")
        }
    }

    var detail: String {
        switch self {
        case .extraMoves: return L10n.tr("booster.extraMoves.detail")
        case .bombPack: return L10n.tr("booster.bombPack.detail")
        case .colorBlast: return L10n.tr("booster.colorBlast.detail")
        }
    }

    var artworkName: String {
        switch self {
        case .extraMoves: return "BoosterExtraMoves"
        case .bombPack: return "BoosterBombPack"
        case .colorBlast: return "BoosterColorBlast"
        }
    }

    static let startingCount = 5
}
