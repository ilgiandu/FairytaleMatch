import SwiftUI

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

    /// Card + button accent gradient for this obstacle.
    func accentColors(theme: BoardTheme = BoardThemeContext.current) -> [Color] {
        switch (self, theme) {
        case (.ice, .gems):
            return [
                Color(red: 0.35, green: 0.62, blue: 0.95),
                Color(red: 0.55, green: 0.82, blue: 1.0)
            ]
        case (.stone, .gems):
            return [
                Color(red: 0.55, green: 0.42, blue: 0.32),
                Color(red: 0.78, green: 0.62, blue: 0.42)
            ]
        case (.chain, .gems):
            return [
                Color(red: 0.42, green: 0.28, blue: 0.62),
                Color(red: 0.72, green: 0.48, blue: 0.92)
            ]
        case (.ice, .marineRelics):
            return [Color.cyan, Color(red: 0.45, green: 0.75, blue: 0.95)]
        case (.stone, .marineRelics):
            return [
                Color(red: 0.95, green: 0.42, blue: 0.48),
                Color(red: 0.85, green: 0.55, blue: 0.35)
            ]
        case (.chain, .marineRelics):
            return [
                Color(red: 0.45, green: 0.22, blue: 0.65),
                Color(red: 0.72, green: 0.45, blue: 0.95)
            ]
        }
    }

    /// Full-screen scrim tint behind the card.
    func scrimColors(theme: BoardTheme = BoardThemeContext.current) -> [Color] {
        switch (self, theme) {
        case (.ice, .gems):
            return [
                Color(red: 0.08, green: 0.18, blue: 0.32).opacity(0.92),
                Color(red: 0.12, green: 0.28, blue: 0.42).opacity(0.88)
            ]
        case (.stone, .gems):
            return [
                Color(red: 0.18, green: 0.12, blue: 0.08).opacity(0.92),
                Color(red: 0.28, green: 0.20, blue: 0.12).opacity(0.88)
            ]
        case (.chain, .gems):
            return [
                Color(red: 0.12, green: 0.06, blue: 0.20).opacity(0.92),
                Color(red: 0.22, green: 0.10, blue: 0.32).opacity(0.88)
            ]
        case (.ice, .marineRelics):
            return [
                Color(red: 0.04, green: 0.22, blue: 0.32).opacity(0.92),
                Color(red: 0.08, green: 0.30, blue: 0.40).opacity(0.88)
            ]
        case (.stone, .marineRelics):
            return [
                Color(red: 0.28, green: 0.08, blue: 0.12).opacity(0.92),
                Color(red: 0.35, green: 0.14, blue: 0.16).opacity(0.88)
            ]
        case (.chain, .marineRelics):
            return [
                Color(red: 0.12, green: 0.04, blue: 0.22).opacity(0.92),
                Color(red: 0.20, green: 0.08, blue: 0.32).opacity(0.88)
            ]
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
