import Foundation

enum ObstacleTipKind: String, CaseIterable, Identifiable {
    case ice
    case stone
    case chain

    var id: String { rawValue }

    func title(theme: BoardTheme = BoardThemeContext.current) -> String {
        switch (self, theme) {
        case (.ice, .gems): return L10n.tr("obstacle.ice.title")
        case (.stone, .gems): return L10n.tr("obstacle.stone.title")
        case (.chain, .gems): return L10n.tr("obstacle.chain.title")
        case (.ice, .marineRelics): return L10n.tr("obstacle.foam.title")
        case (.stone, .marineRelics): return L10n.tr("obstacle.coral.title")
        case (.chain, .marineRelics): return L10n.tr("obstacle.tentacle.title")
        }
    }

    /// Board token used as the tip hero (Primordial obstacles / marine relics).
    func tipAssetName(theme: BoardTheme = BoardThemeContext.current) -> String {
        switch (self, theme) {
        case (.ice, .gems): return "GemSapphireIced"
        case (.stone, .gems): return "ObstacleStone"
        case (.chain, .gems): return "ObstacleChainAmethyst"
        case (.ice, .marineRelics): return "RelicPearlFoam"
        case (.stone, .marineRelics): return "ObstacleCoral"
        case (.chain, .marineRelics): return "RelicPearlTentacle"
        }
    }

    func message(theme: BoardTheme = BoardThemeContext.current) -> String {
        switch (self, theme) {
        case (.ice, .gems): return L10n.tr("obstacle.ice.message")
        case (.stone, .gems): return L10n.tr("obstacle.stone.message")
        case (.chain, .gems): return L10n.tr("obstacle.chain.message")
        case (.ice, .marineRelics): return L10n.tr("obstacle.foam.message")
        case (.stone, .marineRelics): return L10n.tr("obstacle.coral.message")
        case (.chain, .marineRelics): return L10n.tr("obstacle.tentacle.message")
        }
    }

    /// Persistence key — marine tips are separate so they still show after seeing crystal obstacles.
    func storageKey(theme: BoardTheme) -> String {
        switch (self, theme) {
        case (.ice, .marineRelics): return "foam"
        case (.stone, .marineRelics): return "coral"
        case (.chain, .marineRelics): return "tentacle"
        default: return rawValue
        }
    }

    static func tips(in layout: BoardLayout?) -> [ObstacleTipKind] {
        guard let layout else { return [] }
        var tips: [ObstacleTipKind] = []
        if layout.containsIce { tips.append(.ice) }
        if layout.containsStone { tips.append(.stone) }
        if layout.containsChain { tips.append(.chain) }
        return tips
    }
}
