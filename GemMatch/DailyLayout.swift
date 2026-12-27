import SwiftUI

/// Pose families for Daily and the gem collection.
enum DailyPoseFamily: String, Equatable {
    case compactPortrait
    case largePortrait
    case compactLandscape
    case largeLandscape
}

/// Declared measurements for each Daily / collection pose.
struct DailyPoseMetrics: Equatable {
    var family: DailyPoseFamily
    var canvas: CGSize
    var columnMaxWidth: CGFloat
    var usesTwoColumns: Bool
    var playButtonAnchored: Bool
    var compactChrome: Bool
    var fillsPortraitHeight: Bool
    var contentPadding: CGFloat
    var stackSpacing: CGFloat
    var heroGem: CGFloat
    var collectionPreviewGem: CGFloat
    var collectionCellSide: CGFloat
    var collectionColumns: Int
    var headerTitleSize: CGFloat
    var playButtonMinHeight: CGFloat
    var panelPaddingHorizontal: CGFloat
    var panelPaddingVertical: CGFloat
    var detailIcon: CGFloat
    var playButtonIcon: CGFloat
    var prizeSeal: CGFloat
    var prizeBookmark: CGFloat
    var popupHero: CGFloat
    var popupMaxWidth: CGFloat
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

enum DailyLayout {
    static let playButtonMinHeight: CGFloat = 56
    static let touchTarget: CGFloat = 44
    static let collectionSlotCount = 10
    static let prizeSlots: [Int] = [3, 5, 7, 10]
    static let largePortraitColumnCap: CGFloat = 760
    static let largeLandscapeColumnGap: CGFloat = 20

    /// Frame ornament depth measured on the nine-sliced UIPanel.
    static let panelOrnamentHorizontal: CGFloat = 16
    static let panelOrnamentVertical: CGFloat = 16
    /// Absolute floors: 28pt / 24pt beyond the frame ornament.
    static let panelPaddingHorizontalFloor: CGFloat = panelOrnamentHorizontal + 28
    static let panelPaddingVerticalFloor: CGFloat = panelOrnamentVertical + 24

    static let detailIconFloor: CGFloat = 34
    static let playButtonIconFloor: CGFloat = 28
    static let prizeSealFloor: CGFloat = 26
    static let prizeBookmarkFloor: CGFloat = 24
    static let collectionPreviewGemFloor: CGFloat = 26

    static let detailIcon: CGFloat = 36
    static let playButtonIcon: CGFloat = 36
    static let prizeSeal: CGFloat = 26
    static let prizeBookmark: CGFloat = 24
    static let popupHeroFloor: CGFloat = 72
    static let popupMaxWidthCap: CGFloat = 420

    static func family(for canvas: CGSize) -> DailyPoseFamily {
        let landscape = canvas.width > canvas.height + 24
        if landscape {
            return canvas.height < 500 ? .compactLandscape : .largeLandscape
        }
        return canvas.width >= 640 ? .largePortrait : .compactPortrait
    }

    static func metrics(for canvas: CGSize) -> DailyPoseMetrics {
        let family = family(for: canvas)
        let padding = contentPadding(family: family)
        let column = columnMaxWidth(family: family, canvas: canvas, padding: padding)
        let twoColumns = family == .largeLandscape
        let panelH = panelPaddingHorizontal(family: family)
        let panelV = panelPaddingVertical(family: family)
        let gridWidth = collectionGridWidth(
            family: family,
            canvas: canvas,
            columnMaxWidth: column,
            padding: padding,
            twoColumns: twoColumns,
            panelPaddingHorizontal: panelH
        )
        let columns = 5
        let spacing = collectionSpacing(family: family)
        let rawSide = floor((gridWidth - spacing * CGFloat(columns - 1)) / CGFloat(columns))
        let maxSide = collectionMaxCellSide(family: family)
        let cellSide = min(maxSide, max(44, rawSide))

        return DailyPoseMetrics(
            family: family,
            canvas: canvas,
            columnMaxWidth: column,
            usesTwoColumns: twoColumns,
            playButtonAnchored: family == .compactPortrait || family == .compactLandscape,
            compactChrome: family == .compactPortrait || family == .compactLandscape,
            fillsPortraitHeight: family == .largePortrait,
            contentPadding: padding,
            stackSpacing: stackSpacing(family: family),
            heroGem: heroGem(family: family),
            collectionPreviewGem: collectionPreviewGem(family: family),
            collectionCellSide: cellSide,
            collectionColumns: columns,
            headerTitleSize: family == .compactLandscape ? 24 : (family == .largePortrait || family == .largeLandscape ? 30 : 28),
            playButtonMinHeight: playButtonMinHeight,
            panelPaddingHorizontal: panelH,
            panelPaddingVertical: panelV,
            detailIcon: detailIcon,
            playButtonIcon: playButtonIcon,
            prizeSeal: prizeSeal,
            prizeBookmark: prizeBookmark,
            popupHero: popupHero(family: family),
            popupMaxWidth: popupMaxWidth(family: family, canvas: canvas, padding: padding),
            scrollBottomInset: family == .compactLandscape ? 16 : 12
        )
    }

    static func contentPadding(family: DailyPoseFamily) -> CGFloat {
        switch family {
        case .compactPortrait, .compactLandscape:
            return 16
        case .largePortrait, .largeLandscape:
            return 28
        }
    }

    static func panelPaddingHorizontal(family: DailyPoseFamily) -> CGFloat {
        switch family {
        case .compactPortrait, .compactLandscape:
            return 44
        case .largePortrait, .largeLandscape:
            return 48
        }
    }

    static func panelPaddingVertical(family: DailyPoseFamily) -> CGFloat {
        switch family {
        case .compactPortrait, .compactLandscape:
            return 40
        case .largePortrait, .largeLandscape:
            return 44
        }
    }

    static func stackSpacing(family: DailyPoseFamily) -> CGFloat {
        switch family {
        case .compactPortrait, .compactLandscape:
            return 10
        case .largePortrait:
            return 22
        case .largeLandscape:
            return 16
        }
    }

    static func columnMaxWidth(family: DailyPoseFamily, canvas: CGSize, padding: CGFloat) -> CGFloat {
        let inner = max(0, canvas.width - padding * 2)
        switch family {
        case .compactPortrait, .compactLandscape:
            return inner
        case .largePortrait:
            return min(largePortraitColumnCap, inner)
        case .largeLandscape:
            return inner
        }
    }

    static func collectionSpacing(family: DailyPoseFamily) -> CGFloat {
        family == .compactPortrait || family == .compactLandscape ? 8 : 14
    }

    static func collectionMaxCellSide(family: DailyPoseFamily) -> CGFloat {
        switch family {
        case .compactPortrait:
            return 62
        case .compactLandscape:
            return 58
        case .largePortrait:
            return 124
        case .largeLandscape:
            return 88
        }
    }

    static func heroGem(family: DailyPoseFamily) -> CGFloat {
        switch family {
        case .compactPortrait:
            return 64
        case .compactLandscape:
            return 56
        case .largePortrait:
            return 128
        case .largeLandscape:
            return 92
        }
    }

    static func collectionPreviewGem(family: DailyPoseFamily) -> CGFloat {
        switch family {
        case .compactPortrait, .compactLandscape:
            return 26
        case .largePortrait:
            return 36
        case .largeLandscape:
            return 32
        }
    }

    static func popupHero(family: DailyPoseFamily) -> CGFloat {
        switch family {
        case .compactPortrait, .compactLandscape:
            return 80
        case .largePortrait, .largeLandscape:
            return 96
        }
    }

    static func popupMaxWidth(family: DailyPoseFamily, canvas: CGSize, padding: CGFloat) -> CGFloat {
        let inner = max(0, canvas.width - padding * 2)
        switch family {
        case .compactPortrait, .compactLandscape:
            return min(380, inner)
        case .largePortrait, .largeLandscape:
            return min(popupMaxWidthCap, inner)
        }
    }

    private static func collectionGridWidth(
        family: DailyPoseFamily,
        canvas: CGSize,
        columnMaxWidth: CGFloat,
        padding: CGFloat,
        twoColumns: Bool,
        panelPaddingHorizontal: CGFloat
    ) -> CGFloat {
        let inner = max(0, canvas.width - padding * 2)
        let panelWidth: CGFloat
        if twoColumns {
            panelWidth = max(0, (inner - largeLandscapeColumnGap) / 2)
        } else if family == .largePortrait {
            panelWidth = columnMaxWidth
        } else {
            panelWidth = inner
        }
        return max(0, panelWidth - panelPaddingHorizontal * 2)
    }
}

/// Gold proprietary chevron. The catalog art points left; mirror it for forward.
struct DailyChevronIcon: View {
    var size: CGFloat = 28
    var mirrored: Bool = false

    var body: some View {
        StorybookIcon(name: StorybookIconAsset.chevron, size: size)
            .scaleEffect(x: mirrored ? -1 : 1, y: 1)
    }
}

struct DailyBackButton: View {
    var action: () -> Void
    var accessibilityLabel: String

    var body: some View {
        Button(action: action) {
            DailyChevronIcon(size: 30, mirrored: false)
                .frame(width: DailyLayout.touchTarget, height: DailyLayout.touchTarget)
                .contentShape(Rectangle())
        }
        .buttonStyle(PressedButtonStyle())
        .accessibilityLabel(accessibilityLabel)
    }
}

/// Three proprietary star medals for the best Daily score.
struct DailyStarsRow: View {
    var filled: Int
    var size: CGFloat = 20
    var spacing: CGFloat = 4

    var body: some View {
        HStack(spacing: spacing) {
            ForEach(1...3, id: \.self) { index in
                StorybookIcon(name: StorybookIconAsset.stars, size: size)
                    .opacity(index <= filled ? 1 : 0.28)
            }
        }
        .accessibilityLabel("\(filled) / 3")
    }
}
