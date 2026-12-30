import SwiftUI

/// Pose families for the Adventures list.
enum AdventurePoseFamily: String, Equatable {
    case compactPortrait
    case largePortrait
    case compactLandscape
    case largeLandscape
}

/// Where the Adventures cards sit on each canvas.
enum AdventurePlacement: Equatable {
    /// Classic portrait, Duo closed, and classic landscape: one scrolling column.
    case singleColumn
    /// Duo open portrait and iPad portrait: one wide centered column.
    case centeredColumn
    /// Duo open landscape and iPad landscape: library full width, stories in two columns.
    case twoColumnCards
    /// Duo fold: playable stories on one pane, locked stories on the other.
    case hingePanes
}

/// Declared measurements for each Adventures pose.
struct AdventurePoseMetrics: Equatable {
    var family: AdventurePoseFamily
    var canvas: CGSize
    var contentPaddingLeading: CGFloat
    var contentPaddingTrailing: CGFloat
    var contentWidth: CGFloat
    var columnMaxWidth: CGFloat
    var columnGap: CGFloat
    var usesTwoColumns: Bool
    var compactChrome: Bool
    var stackSpacing: CGFloat
    var cardPaddingHorizontal: CGFloat
    var cardPaddingVertical: CGFloat
    var cardCorner: CGFloat
    var headerTitleSize: CGFloat
    var portraitSide: CGFloat
    var bookWidth: CGFloat
    var bookHeight: CGFloat
    var chevron: CGFloat
    var lockIcon: CGFloat
    var futureIcon: CGFloat
    var scrollBottomInset: CGFloat
}

enum AdventureChrome {
    static let gold = Color(red: 0.86, green: 0.70, blue: 0.32)
    static let ivory = Color(red: 0.98, green: 0.96, blue: 0.90)
    static let night = Color(red: 0.063, green: 0.114, blue: 0.259)
    static let nightDeep = Color(red: 0.039, green: 0.078, blue: 0.188)
    static let lockedNight = Color(red: 0.078, green: 0.133, blue: 0.306)
    static let lockedNightDeep = Color(red: 0.051, green: 0.090, blue: 0.220)
    static let frameWidth: CGFloat = 2
    static let portraitRing: CGFloat = 3
}

enum AdventureIconAsset {
    static let flame = "IconFlame"
    static let leaf = "IconLeaf"
    static let lock = "IconLock"

    static let screen: [String] = [flame, leaf, lock, StorybookIconAsset.chevron, StorybookIconAsset.stars]
}

enum AdventureLayout {
    /// Centered column on large portrait. Wide iPad stays inset; Duo open fills the inner width.
    static let largePortraitColumnCap: CGFloat = 720
    /// Extra trailing inset so the Duo side menu stays clear of cards and lives.
    static let duoSideMenuTrailing: CGFloat = 36

    static func family(for canvas: CGSize) -> AdventurePoseFamily {
        let landscape = canvas.width > canvas.height + 24
        if landscape {
            return canvas.height < 500 ? .compactLandscape : .largeLandscape
        }
        return canvas.width >= 640 ? .largePortrait : .compactPortrait
    }

    static func placement(for canvas: CGSize, verticalHinge: Bool, horizontalHinge: Bool) -> AdventurePlacement {
        if verticalHinge || horizontalHinge {
            return .hingePanes
        }
        switch family(for: canvas) {
        case .compactPortrait, .compactLandscape:
            return .singleColumn
        case .largePortrait:
            return .centeredColumn
        case .largeLandscape:
            return .twoColumnCards
        }
    }

    static func metrics(for canvas: CGSize) -> AdventurePoseMetrics {
        let family = family(for: canvas)
        let leading = contentPadding(family: family)
        let trailing = trailingPadding(family: family, canvas: canvas)
        let contentWidth = max(0, canvas.width - leading - trailing)
        let twoColumns = family == .largeLandscape
        let gap = twoColumns ? columnGap : 0
        let columnMax: CGFloat
        if twoColumns {
            columnMax = contentWidth
        } else if family == .largePortrait {
            columnMax = min(largePortraitColumnCap, contentWidth)
        } else {
            columnMax = contentWidth
        }

        return AdventurePoseMetrics(
            family: family,
            canvas: canvas,
            contentPaddingLeading: leading,
            contentPaddingTrailing: trailing,
            contentWidth: contentWidth,
            columnMaxWidth: columnMax,
            columnGap: gap,
            usesTwoColumns: twoColumns,
            compactChrome: family == .compactPortrait || family == .compactLandscape,
            stackSpacing: stackSpacing(family: family),
            cardPaddingHorizontal: 16,
            cardPaddingVertical: family == .compactLandscape ? 12 : 15,
            cardCorner: 24,
            headerTitleSize: headerTitleSize(family: family),
            portraitSide: family == .compactLandscape ? 72 : 84,
            bookWidth: family == .compactLandscape ? 50 : 58,
            bookHeight: family == .compactLandscape ? 68 : 78,
            chevron: family == .compactPortrait || family == .compactLandscape ? 26 : 28,
            lockIcon: family == .compactPortrait || family == .compactLandscape ? 28 : 32,
            futureIcon: family == .compactLandscape ? 40 : 46,
            scrollBottomInset: family == .compactLandscape ? 16 : 28
        )
    }

    /// One column fitted to a Duo pane. Card insets stay on the screen family so the gold frame clearance holds.
    static func fitted(_ screen: AdventurePoseMetrics, to pane: CGSize) -> AdventurePoseMetrics {
        var next = screen
        next.canvas = pane
        let pad = pane.width < 420 ? min(screen.contentPaddingLeading, 12) : min(screen.contentPaddingLeading, 16)
        next.contentPaddingLeading = pad
        next.contentPaddingTrailing = pad
        let inner = max(0, pane.width - pad * 2)
        next.contentWidth = inner
        next.columnMaxWidth = inner
        next.usesTwoColumns = false
        next.columnGap = 0
        return next
    }

    static func contentPadding(family: AdventurePoseFamily) -> CGFloat {
        switch family {
        case .compactPortrait, .compactLandscape:
            return 16
        case .largePortrait, .largeLandscape:
            return 28
        }
    }

    static func trailingPadding(family: AdventurePoseFamily, canvas: CGSize) -> CGFloat {
        let leading = contentPadding(family: family)
        if canvas.width >= 700 {
            return max(leading, duoSideMenuTrailing)
        }
        return leading
    }

    static let columnGap: CGFloat = 16

    static func stackSpacing(family: AdventurePoseFamily) -> CGFloat {
        switch family {
        case .compactLandscape:
            return 12
        case .compactPortrait:
            return 16
        case .largePortrait, .largeLandscape:
            return 18
        }
    }

    static func headerTitleSize(family: AdventurePoseFamily) -> CGFloat {
        switch family {
        case .compactLandscape:
            return 26
        case .largePortrait, .largeLandscape:
            return 32
        case .compactPortrait:
            return 30
        }
    }
}
