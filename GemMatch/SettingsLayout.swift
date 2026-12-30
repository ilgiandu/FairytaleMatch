import SwiftUI

/// Pose families for Impostazioni.
enum SettingsPoseFamily: String, Equatable {
    case compactPortrait
    case largePortrait
    case compactLandscape
    case largeLandscape
}

/// Where the settings column sits relative to the Duo hinge.
enum SettingsPlacement: Equatable {
    /// Classic portrait and Duo closed: one full column.
    case singleColumn
    /// Duo open portrait and iPad portrait: one centered column with a max width.
    case centeredColumn
    /// Classic and large landscape: two equal columns, each scrolling.
    case twoColumns
    /// Duo open fold: keep the existing pane split, audio and language beside the rest.
    case hingePanes
}

/// Declared measurements for each Impostazioni pose.
struct SettingsPoseMetrics: Equatable {
    var family: SettingsPoseFamily
    var canvas: CGSize
    var contentPadding: CGFloat
    var contentWidth: CGFloat
    var columnMaxWidth: CGFloat
    var columnGap: CGFloat
    var usesTwoColumns: Bool
    var columnsScrollIndependently: Bool
    var compactChrome: Bool
    var stackSpacing: CGFloat
    var panelPaddingHorizontal: CGFloat
    var panelPaddingVertical: CGFloat
    var headerTitleSize: CGFloat
    var rowIcon: CGFloat
    var chevron: CGFloat
    var scrollBottomInset: CGFloat

    var panelInsets: EdgeInsets {
        EdgeInsets(
            top: panelPaddingVertical,
            leading: panelPaddingHorizontal,
            bottom: panelPaddingVertical,
            trailing: panelPaddingHorizontal
        )
    }
}

enum SettingsChrome {
    static let gold = Color(red: 0.86, green: 0.70, blue: 0.32)
    static let ivory = Color(red: 0.98, green: 0.96, blue: 0.90)
    static let night = Color(red: 0.05, green: 0.07, blue: 0.14)
}

enum SettingsLayout {
    /// Centered column on large portrait. Wide iPad stays inset; Duo open fills the inner width.
    static let largePortraitColumnCap: CGFloat = 720
    /// IconSealCheck artwork occupies about 44% of its square canvas.
    static let languageSealArtworkFill: CGFloat = 0.44
    /// Visible seal size in every Settings family. Layout stays inside the 44pt language row.
    static let languageSealVisibleSide: CGFloat = 30
    static var languageSealDrawnSide: CGFloat { languageSealVisibleSide / languageSealArtworkFill }

    static func family(for canvas: CGSize) -> SettingsPoseFamily {
        let landscape = canvas.width > canvas.height + 24
        if landscape {
            return canvas.height < 500 ? .compactLandscape : .largeLandscape
        }
        return canvas.width >= 640 ? .largePortrait : .compactPortrait
    }

    static func placement(for canvas: CGSize, verticalHinge: Bool, horizontalHinge: Bool) -> SettingsPlacement {
        if verticalHinge || horizontalHinge {
            return .hingePanes
        }
        switch family(for: canvas) {
        case .compactPortrait:
            return .singleColumn
        case .largePortrait:
            return .centeredColumn
        case .compactLandscape, .largeLandscape:
            return .twoColumns
        }
    }

    static func metrics(for canvas: CGSize) -> SettingsPoseMetrics {
        let family = family(for: canvas)
        let padding = contentPadding(family: family)
        let contentWidth = max(0, canvas.width - padding * 2)
        let twoColumns = family == .compactLandscape || family == .largeLandscape
        let gap = columnGap(family: family)
        let columnMax: CGFloat
        if twoColumns {
            columnMax = max(0, (contentWidth - gap) / 2)
        } else if family == .largePortrait {
            columnMax = min(largePortraitColumnCap, contentWidth)
        } else {
            columnMax = contentWidth
        }

        return SettingsPoseMetrics(
            family: family,
            canvas: canvas,
            contentPadding: padding,
            contentWidth: contentWidth,
            columnMaxWidth: columnMax,
            columnGap: gap,
            usesTwoColumns: twoColumns,
            columnsScrollIndependently: twoColumns,
            compactChrome: family == .compactPortrait || family == .compactLandscape,
            stackSpacing: stackSpacing(family: family),
            panelPaddingHorizontal: panelPaddingHorizontal(family: family),
            panelPaddingVertical: panelPaddingVertical(family: family),
            headerTitleSize: headerTitleSize(family: family),
            rowIcon: family == .compactPortrait || family == .compactLandscape ? 32 : 36,
            chevron: family == .compactPortrait || family == .compactLandscape ? 22 : 26,
            scrollBottomInset: family == .compactLandscape ? 12 : 20
        )
    }

    /// One column fitted to a Duo pane. Panel insets stay on the screen family so the frame clearance holds.
    static func fitted(_ screen: SettingsPoseMetrics, to pane: CGSize) -> SettingsPoseMetrics {
        var next = screen
        next.canvas = pane
        let pad = pane.width < 420 ? min(screen.contentPadding, 12) : screen.contentPadding
        next.contentPadding = pad
        let inner = max(0, pane.width - pad * 2)
        next.contentWidth = inner
        next.columnMaxWidth = inner
        next.usesTwoColumns = false
        next.columnsScrollIndependently = false
        return next
    }

    static func contentPadding(family: SettingsPoseFamily) -> CGFloat {
        switch family {
        case .compactPortrait, .compactLandscape:
            return 16
        case .largePortrait, .largeLandscape:
            return 28
        }
    }

    static func panelPaddingHorizontal(family: SettingsPoseFamily) -> CGFloat {
        switch family {
        case .compactPortrait, .compactLandscape:
            return DailyLayout.panelPaddingHorizontal(family: .compactPortrait)
        case .largePortrait, .largeLandscape:
            return DailyLayout.panelPaddingHorizontal(family: .largePortrait)
        }
    }

    static func panelPaddingVertical(family: SettingsPoseFamily) -> CGFloat {
        switch family {
        case .compactPortrait, .compactLandscape:
            return DailyLayout.panelPaddingVertical(family: .compactPortrait)
        case .largePortrait, .largeLandscape:
            return DailyLayout.panelPaddingVertical(family: .largePortrait)
        }
    }

    static func columnGap(family: SettingsPoseFamily) -> CGFloat {
        switch family {
        case .compactLandscape:
            return 14
        case .largeLandscape:
            return 22
        case .compactPortrait, .largePortrait:
            return 0
        }
    }

    static func stackSpacing(family: SettingsPoseFamily) -> CGFloat {
        switch family {
        case .compactPortrait, .compactLandscape:
            return 16
        case .largePortrait, .largeLandscape:
            return 20
        }
    }

    static func headerTitleSize(family: SettingsPoseFamily) -> CGFloat {
        switch family {
        case .compactLandscape:
            return 24
        case .largePortrait, .largeLandscape:
            return 30
        case .compactPortrait:
            return 28
        }
    }
}
