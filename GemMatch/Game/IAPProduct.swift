import Foundation

enum IAPProductID: String, CaseIterable, Identifiable {
    case livesPack3 = "gemmatch.lives.pack3"
    case boosterMoves = "gemmatch.booster.moves"
    case boosterBombs = "gemmatch.booster.bombs"
    case boosterColor = "gemmatch.booster.color"
    case starterPack = "gemmatch.starter.pack"

    var id: String { rawValue }

    static let allIDs: [String] = Self.allCases.map(\.rawValue)

    /// Units granted for single-booster packs.
    static let boosterPackCount = 5
    /// Units granted per booster type in the starter pack.
    static let starterBoosterCount = 3
    /// Lives added by the +3 pack (may exceed soft max).
    static let livesPackAmount = 3
    /// Duration of “full lives” (no life loss) from the starter pack.
    static let starterInfiniteLivesSeconds: TimeInterval = 30 * 60

    var shopArtworkName: String {
        switch self {
        case .livesPack3: return "ShopLivesPack"
        case .boosterMoves: return "ShopExtraMoves"
        case .boosterBombs: return "ShopBombPack"
        case .boosterColor: return "ShopColorBlast"
        case .starterPack: return "ShopStarterPack"
        }
    }
}
