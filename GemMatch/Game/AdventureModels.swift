import Foundation

enum AdventureID {
    static let primordial = "primordial_crystal"
    static let shadowSea = "shadow_sea"
    static let emberPeaks = "coming_ember_peaks"
    static let jadeGrove = "coming_jade_grove"
    static let daily = "daily"
}

enum AdventureIcon: Equatable {
    case asset(String)
    case system(String)
}

enum BoardTheme: Equatable {
    case gems
    case marineRelics

    static func forAdventure(_ adventureID: String) -> BoardTheme {
        adventureID == AdventureID.shadowSea ? .marineRelics : .gems
    }
}

struct AdventureDefinition: Identifiable, Equatable {
    let id: String
    let titleKey: String
    let subtitleKey: String
    /// `nil` = always listed as a future stub; `0` = always playable; otherwise requires clearing that primordial level.
    let unlockAfterPrimordialLevel: Int?
    let icon: AdventureIcon
    let accentColors: [String]
    /// Optional ambient banner art for the adventures list.
    let tileBackdrop: String?

    var title: String { L10n.tr(titleKey) }
    var subtitle: String { L10n.tr(subtitleKey) }

    var isFutureStub: Bool { unlockAfterPrimordialLevel == nil }

    /// Hide the real name in the UI until the adventure ships (not Mare d’Ombra).
    var shouldSpoilTitle: Bool {
        isFutureStub && id != AdventureID.shadowSea
    }

    /// Title shown on cards / headers (spoiler placeholder when not yet announced).
    var displayTitle: String {
        shouldSpoilTitle ? L10n.tr("adventure.spoiler.title") : title
    }
}

enum AdventureCatalog {
    static let all: [AdventureDefinition] = [
        AdventureDefinition(
            id: AdventureID.primordial,
            titleKey: "adventure.primordial.title",
            subtitleKey: "adventure.primordial.subtitle",
            unlockAfterPrimordialLevel: 0,
            icon: .asset("LiraFace"),
            accentColors: ["pink", "orange"],
            tileBackdrop: "AdventureTilePrimordial"
        ),
        AdventureDefinition(
            id: AdventureID.shadowSea,
            titleKey: "adventure.shadow.title",
            subtitleKey: "adventure.shadow.subtitle",
            // Unlocks after clearing the Primordial Crystal finale (level 50, end of chapter 5).
            unlockAfterPrimordialLevel: 50,
            icon: .asset("GianduFace"),
            accentColors: ["indigo", "cyan"],
            tileBackdrop: "AdventureTileShadowSea"
        ),
        AdventureDefinition(
            id: AdventureID.emberPeaks,
            titleKey: "adventure.coming2.title",
            subtitleKey: "adventure.coming.subtitle",
            unlockAfterPrimordialLevel: nil,
            icon: .system("flame.fill"),
            accentColors: ["orange", "red"],
            tileBackdrop: nil
        ),
        AdventureDefinition(
            id: AdventureID.jadeGrove,
            titleKey: "adventure.coming3.title",
            subtitleKey: "adventure.coming.subtitle",
            unlockAfterPrimordialLevel: nil,
            icon: .system("leaf.fill"),
            accentColors: ["green", "mint"],
            tileBackdrop: nil
        )
    ]

    static func adventure(id: String) -> AdventureDefinition? {
        all.first { $0.id == id }
    }

    static var defaultPlayable: AdventureDefinition {
        all.first { $0.id == AdventureID.primordial }!
    }
}
