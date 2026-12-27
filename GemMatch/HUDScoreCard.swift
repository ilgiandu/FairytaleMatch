import SwiftUI

/// Score card chrome for play: medallions in portrait, a wide banner on compact landscape,
/// and stacked wells on large landscape.
enum HUDScoreCardStyle: Equatable {
    /// HUDCardC: combo ribbon, side medallions, central objective.
    case medallions
    /// HUDCardA: combo ribbon, large objective, moves and points beside it.
    case banner
    /// HUDCardB: combo ribbon, large objective, moves and points below.
    case stacked

    var assetName: String {
        switch self {
        case .medallions: return HUDScoreCardAsset.cardC
        case .banner: return HUDScoreCardAsset.cardA
        case .stacked: return HUDScoreCardAsset.cardB
        }
    }

    var sourceSize: CGSize {
        switch self {
        case .medallions: return HUDScoreCardAsset.cardCSize
        case .banner: return HUDScoreCardAsset.cardASize
        case .stacked: return HUDScoreCardAsset.cardBSize
        }
    }

    var aspectRatio: CGFloat {
        sourceSize.width / sourceSize.height
    }
}

enum HUDScoreCardAsset {
    static let cardA = "HUDCardA"
    static let cardC = "HUDCardC"
    static let cardB = "HUDCardB"
    static let iconObjective = "IconObjective"
    static let iconMoves = "IconMoves"
    static let iconPoints = "IconPoints"

    static let cardASize = CGSize(width: 1994, height: 619)
    static let cardCSize = CGSize(width: 2150, height: 647)
    static let cardBSize = CGSize(width: 926, height: 1797)

    static let allCards: [String] = [cardA, cardC, cardB]
    static let allIcons: [String] = [iconObjective, iconMoves, iconPoints]

    /// Visible glyph fill inside the 1024² icon canvases.
    static func glyphFillScale(for name: String) -> CGFloat {
        switch name {
        case iconMoves: return 1.78
        case iconPoints: return 1.62
        case iconObjective: return 1.48
        default: return 1
        }
    }
}

/// Normalized empty wells measured on the source PNGs, origin top-leading.
/// Each rect is the inner painted compartment; content is centered in that rect.
enum HUDScoreCardWells {
    struct Layout: Equatable {
        var ribbon: CGRect
        var objective: CGRect
        var moves: CGRect
        var points: CGRect
    }

    /// HUDCardC 2150×647. Inner gold frames of ribbon, objective and side medallions.
    static let medallions = Layout(
        ribbon: CGRect(x: 0.3530, y: 0.0386, width: 0.2967, height: 0.1530),
        objective: CGRect(x: 0.2437, y: 0.2813, width: 0.5153, height: 0.6662),
        moves: CGRect(x: 0.0256, y: 0.3029, width: 0.1651, height: 0.5533),
        points: CGRect(x: 0.8112, y: 0.3029, width: 0.1633, height: 0.5533)
    )

    /// HUDCardA 1994×619. Inner gold frames of ribbon, objective, moves and points.
    static let banner = Layout(
        ribbon: CGRect(x: 0.3290, y: 0.0291, width: 0.3420, height: 0.1696),
        objective: CGRect(x: 0.0893, y: 0.3263, width: 0.3596, height: 0.5541),
        moves: CGRect(x: 0.4779, y: 0.3150, width: 0.1976, height: 0.5784),
        points: CGRect(x: 0.7016, y: 0.3376, width: 0.2086, height: 0.5654)
    )

    /// HUDCardB 926×1797. Inner gold frames of ribbon, objective, moves and points.
    static let stacked = Layout(
        ribbon: CGRect(x: 0.2009, y: 0.0106, width: 0.5961, height: 0.0534),
        objective: CGRect(x: 0.1004, y: 0.0890, width: 0.7959, height: 0.5504),
        moves: CGRect(x: 0.0659, y: 0.6822, width: 0.4006, height: 0.1964),
        points: CGRect(x: 0.5346, y: 0.6822, width: 0.3844, height: 0.1987)
    )

    static func layout(for style: HUDScoreCardStyle) -> Layout {
        switch style {
        case .medallions: return medallions
        case .banner: return banner
        case .stacked: return stacked
        }
    }
}

/// Play chrome sizes. Combo text never participates in these measurements.
enum PlayHUDLayout {
    static let portraitHorizontalPadding: CGFloat = 10
    static let landscapeChromeMin: CGFloat = 260
    static let landscapeChromeMax: CGFloat = 380
    static let landscapeChromeFraction: CGFloat = 0.36
    static let landscapeCompactChromeFraction: CGFloat = 0.48
    static let landscapeClassicMaxHeight: CGFloat = 500
    static let landscapeClassicMaxWidth: CGFloat = 1000
    static let landscapeHeaderStackedHeight: CGFloat = 92
    static let landscapeHeaderInlineHeight: CGFloat = 48
    static let landscapeBoosterHeight: CGFloat = 78
    static let landscapePlayVerticalPadding: CGFloat = 16

    static func style(forCanvas size: CGSize) -> HUDScoreCardStyle {
        if size.width > size.height + 24 {
            return usesCompactLandscapeChrome(forCanvas: size) ? .banner : .stacked
        }
        return .medallions
    }

    /// Short, relatively narrow landscape canvases are classic iPhone play.
    /// Duo open landscape and iPad stay on the existing stacked card.
    static func usesCompactLandscapeChrome(forCanvas size: CGSize) -> Bool {
        size.width > size.height + 24
            && size.height < landscapeClassicMaxHeight
            && size.width < landscapeClassicMaxWidth
    }

    static func landscapeChromeWidth(canvasWidth: CGFloat) -> CGFloat {
        min(landscapeChromeMax, max(landscapeChromeMin, canvasWidth * landscapeChromeFraction))
    }

    static func landscapeChromeWidth(canvas: CGSize) -> CGFloat {
        let base = landscapeChromeWidth(canvasWidth: canvas.width)
        guard usesCompactLandscapeChrome(forCanvas: canvas) else { return base }
        let heightLimitedBoard = canvas.height - landscapePlayVerticalPadding
        let maxChromeKeepingBoard = canvas.width - heightLimitedBoard - 28
        let widened = max(base, canvas.width * landscapeCompactChromeFraction)
        return min(widened, max(base, maxChromeKeepingBoard))
    }

    static func landscapeChromePadding(compact: Bool) -> (top: CGFloat, bottom: CGFloat, spacing: CGFloat) {
        compact ? (4, 6, 4) : (8, 12, 6)
    }

    static func landscapeHeaderHeight(compactChrome: Bool) -> CGFloat {
        compactChrome ? landscapeHeaderInlineHeight : landscapeHeaderStackedHeight
    }

    static func landscapeAvailableCardHeight(canvas: CGSize) -> CGFloat {
        let compact = usesCompactLandscapeChrome(forCanvas: canvas)
        let pad = landscapeChromePadding(compact: compact)
        let used = landscapePlayVerticalPadding
            + pad.top
            + pad.bottom
            + landscapeHeaderHeight(compactChrome: compact)
            + landscapeBoosterHeight
            + pad.spacing * 2
        return max(96, canvas.height - used)
    }

    /// HUDCardC follows the portrait canvas and the board: full usable width on
    /// compact phones, and never the old 136 pt height cap that shrank wide canvases.
    static func portraitCardSize(
        canvas: CGSize,
        compact: Bool,
        headerHeight: CGFloat,
        boosterHeight: CGFloat
    ) -> CGSize {
        let aspect = HUDScoreCardStyle.medallions.aspectRatio
        let maxWidth = max(120, canvas.width - portraitHorizontalPadding * 2)
        var cardWidth = maxWidth
        for _ in 0..<8 {
            let cardHeight = cardWidth / aspect
            let board = portraitBoardSide(
                canvas: canvas,
                compact: compact,
                headerHeight: headerHeight,
                boosterHeight: boosterHeight,
                cardHeight: cardHeight
            )
            let target = min(maxWidth, max(board, maxWidth * 0.72))
            if abs(target - cardWidth) < 0.4 {
                cardWidth = target
                break
            }
            cardWidth = target
        }
        cardWidth = min(maxWidth, max(120, cardWidth))
        return CGSize(width: cardWidth, height: cardWidth / aspect)
    }

    static func portraitCardSize(canvasWidth: CGFloat) -> CGSize {
        portraitCardSize(
            canvas: CGSize(width: canvasWidth, height: 10_000),
            compact: canvasWidth < 420,
            headerHeight: canvasWidth < 420 ? 48 : 52,
            boosterHeight: canvasWidth < 420 ? 78 : 92
        )
    }

    /// Fits HUDCardA across the compact landscape chrome slot.
    static func bannerCardSize(chromeWidth: CGFloat, availableHeight: CGFloat) -> CGSize {
        let maxWidth = max(72, chromeWidth - 16)
        let maxHeight = max(72, availableHeight)
        let aspect = HUDScoreCardStyle.banner.aspectRatio
        var width = maxWidth
        var height = width / aspect
        if height > maxHeight {
            height = maxHeight
            width = height * aspect
        }
        return CGSize(width: width, height: height)
    }

    /// Fits HUDCardB in the landscape chrome slot under the header and above the boosters.
    static func stackedCardSize(chromeWidth: CGFloat, availableHeight: CGFloat) -> CGSize {
        let maxWidth = max(72, chromeWidth - 16)
        let maxHeight = max(96, availableHeight)
        let aspect = HUDScoreCardStyle.stacked.aspectRatio
        var height = maxHeight
        var width = height * aspect
        if width > maxWidth {
            width = maxWidth
            height = width / aspect
        }
        return CGSize(width: width, height: height)
    }

    static func landscapeCardSize(chromeWidth: CGFloat, availableHeight: CGFloat) -> CGSize {
        stackedCardSize(chromeWidth: chromeWidth, availableHeight: availableHeight)
    }

    static func landscapeCardSize(
        canvas: CGSize,
        chromeWidth: CGFloat,
        availableHeight: CGFloat
    ) -> CGSize {
        if style(forCanvas: canvas) == .banner {
            return bannerCardSize(chromeWidth: chromeWidth, availableHeight: availableHeight)
        }
        return stackedCardSize(chromeWidth: chromeWidth, availableHeight: availableHeight)
    }

    static func landscapeCardSize(canvas: CGSize) -> CGSize {
        landscapeCardSize(
            canvas: canvas,
            chromeWidth: landscapeChromeWidth(canvas: canvas),
            availableHeight: landscapeAvailableCardHeight(canvas: canvas)
        )
    }

    static func portraitBoardSide(
        canvas: CGSize,
        compact: Bool,
        headerHeight: CGFloat,
        boosterHeight: CGFloat
    ) -> CGFloat {
        let card = portraitCardSize(
            canvas: canvas,
            compact: compact,
            headerHeight: headerHeight,
            boosterHeight: boosterHeight
        )
        return portraitBoardSide(
            canvas: canvas,
            compact: compact,
            headerHeight: headerHeight,
            boosterHeight: boosterHeight,
            cardHeight: card.height
        )
    }

    private static func portraitBoardSide(
        canvas: CGSize,
        compact: Bool,
        headerHeight: CGFloat,
        boosterHeight: CGFloat,
        cardHeight: CGFloat
    ) -> CGFloat {
        let spacing: CGFloat = compact ? 4 : 8
        let top: CGFloat = compact ? 2 : 6
        let bottom: CGFloat = compact ? 4 : 8
        let chrome = top + bottom + headerHeight + cardHeight + boosterHeight + spacing * 3
        let remaining = canvas.height - chrome
        let widthLimit = canvas.width - portraitHorizontalPadding * 2
        return max(120, min(widthLimit, remaining))
    }

    static func landscapeBoardSide(canvas: CGSize) -> CGFloat {
        let chrome = landscapeChromeWidth(canvas: canvas)
        return max(120, min(canvas.height - 16, canvas.width - chrome - 28))
    }

    /// ArrangementView split padding around the board.
    static let splitBoardPadding: CGFloat = 6
    /// Square corner of the board must sit inside the 59 pt Duo display corner.
    static let duoOpenLandscapeCornerClearance: CGFloat = 18

    /// Inner open-landscape canvas after the trailing rail and home indicator.
    static func isDuoOpenLandscapeCanvas(_ size: CGSize) -> Bool {
        size.width > size.height + 24
            && size.width >= 800 && size.width < 980
            && size.height >= 560 && size.height < 740
    }

    /// Extra leading/top inset only when that edge sits on the physical display corner.
    static func splitBoardInsets(
        canvas: CGSize,
        safeLeading: CGFloat,
        safeTop: CGFloat
    ) -> EdgeInsets {
        var insets = EdgeInsets(
            top: splitBoardPadding,
            leading: splitBoardPadding,
            bottom: splitBoardPadding,
            trailing: splitBoardPadding
        )
        guard isDuoOpenLandscapeCanvas(canvas) else { return insets }
        if safeLeading < 1 {
            insets.leading = duoOpenLandscapeCornerClearance
        }
        if safeTop < 1 {
            insets.top = duoOpenLandscapeCornerClearance
        }
        return insets
    }

    static func splitBoardSide(slot: CGFloat, insets: EdgeInsets) -> CGFloat {
        max(120, min(slot - insets.leading - insets.trailing, slot - insets.top - insets.bottom))
    }

    /// Combo visibility is ignored: the ribbon is part of the card, not a layout row.
    static func boardSide(
        canvas: CGSize,
        compact: Bool,
        headerHeight: CGFloat,
        boosterHeight: CGFloat,
        comboVisible: Bool
    ) -> CGFloat {
        _ = comboVisible
        if style(forCanvas: canvas) != .medallions {
            return landscapeBoardSide(canvas: canvas)
        }
        return portraitBoardSide(
            canvas: canvas,
            compact: compact,
            headerHeight: headerHeight,
            boosterHeight: boosterHeight
        )
    }

    static func medallionValuePointSize(cardWidth: CGFloat, digits: Int, dynamicType: CGFloat) -> CGFloat {
        let base = min(20, max(13, cardWidth * 0.046)) * dynamicType
        if digits >= 5 {
            return base * 0.72
        }
        if digits >= 4 {
            return base * 0.86
        }
        return base
    }

    /// Icon stays only when the well can hold icon, number and full label at readable sizes.
    static func metricShowsIcon(wellSize: CGSize, circular: Bool) -> Bool {
        let minIcon: CGFloat = 14
        let minNumber: CGFloat = 13
        let minLabel: CGFloat = 8
        let gaps: CGFloat = 4
        let neededHeight = minIcon + minNumber + minLabel + gaps
        let neededWidth: CGFloat = circular ? 48 : 52
        return wellSize.height >= neededHeight && wellSize.width >= neededWidth
            && wellSize.height >= 54
    }

    static func objectiveShowsIcon(wellSize: CGSize) -> Bool {
        wellSize.width >= 88 && wellSize.height >= 52
    }

    static func cardFont(size: CGFloat, weight: Font.Weight) -> Font {
        .system(size: size, weight: weight, design: .serif)
    }
}

struct HUDScoreCard: View {
    @Bindable var game: Match3Game
    var style: HUDScoreCardStyle
    var compact: Bool = false

    var body: some View {
        Image(style.assetName)
            .renderingMode(.original)
            .resizable()
            .interpolation(.high)
            .scaledToFit()
            .overlay {
                GeometryReader { geo in
                    HUDScoreCardContents(
                        game: game,
                        style: style,
                        compact: compact,
                        size: geo.size
                    )
                }
            }
            .aspectRatio(style.aspectRatio, contentMode: .fit)
            .dynamicTypeSize(...DynamicTypeSize.xxxLarge)
            .accessibilityElement(children: .contain)
    }
}

private struct HUDScoreCardContents: View {
    @Bindable var game: Match3Game
    var style: HUDScoreCardStyle
    var compact: Bool
    var size: CGSize

    @ScaledMetric(relativeTo: .caption) private var typeScale: CGFloat = 1

    var body: some View {
        let wells = HUDScoreCardWells.layout(for: style)
        ZStack(alignment: .topLeading) {
            placed(wells.ribbon) {
                comboRibbon
            }
            placed(wells.objective) {
                objectiveWell
            }
            placed(wells.moves) {
                HUDScoreMetricWell(
                    icon: HUDScoreCardAsset.iconMoves,
                    title: L10n.tr("game.moves"),
                    value: "\(game.movesLeft)",
                    cardSize: size,
                    wellSize: wellSize(wells.moves),
                    circular: style == .medallions,
                    typeScale: typeScale,
                    labelSize: labelFont
                )
            }
            placed(wells.points) {
                HUDScoreMetricWell(
                    icon: HUDScoreCardAsset.iconPoints,
                    title: L10n.tr("game.score"),
                    value: "\(game.score)",
                    cardSize: size,
                    wellSize: wellSize(wells.points),
                    circular: style == .medallions,
                    typeScale: typeScale,
                    labelSize: labelFont
                )
            }
        }
        .frame(width: size.width, height: size.height)
    }

    private func wellSize(_ rect: CGRect) -> CGSize {
        CGSize(width: rect.width * size.width, height: rect.height * size.height)
    }

    private func placed<Content: View>(
        _ rect: CGRect,
        @ViewBuilder content: () -> Content
    ) -> some View {
        content()
            .frame(width: rect.width * size.width, height: rect.height * size.height)
            .position(
                x: (rect.minX + rect.width / 2) * size.width,
                y: (rect.minY + rect.height / 2) * size.height
            )
    }

    private var comboRibbon: some View {
        ZStack {
            if let message = game.lastMessage {
                Text(message)
                    .font(PlayHUDLayout.cardFont(size: ribbonFont, weight: .semibold))
                    .foregroundStyle(.white)
                    .shadow(color: .black.opacity(0.55), radius: 1.1, y: 1)
                    .lineLimit(1)
                    .minimumScaleFactor(0.55)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 6)
                    .transition(.opacity)
                    .accessibilityAddTraits(.updatesFrequently)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .animation(.easeInOut(duration: 0.18), value: game.lastMessage)
        .allowsHitTesting(false)
    }

    private var objectiveWell: some View {
        let well = wellSize(HUDScoreCardWells.layout(for: style).objective)
        let showsIcon = PlayHUDLayout.objectiveShowsIcon(wellSize: well)
        return VStack(spacing: compact ? 2 : max(2, well.height * 0.04)) {
            if showsIcon {
                objectiveGlyph(side: objectiveIconSide)
            }
            Text(game.level.goal.detail)
                .font(PlayHUDLayout.cardFont(size: objectiveFont, weight: .semibold))
                .foregroundStyle(.white)
                .shadow(color: .black.opacity(0.45), radius: 1, y: 1)
                .multilineTextAlignment(.center)
                .lineLimit(2)
                .minimumScaleFactor(0.7)
                .fixedSize(horizontal: false, vertical: true)
            Text(game.objectiveValueText)
                .font(PlayHUDLayout.cardFont(size: objectiveValueFont, weight: .medium))
                .foregroundStyle(.white.opacity(0.92))
                .shadow(color: .black.opacity(0.45), radius: 1, y: 1)
                .monospacedDigit()
                .lineLimit(1)
                .minimumScaleFactor(0.7)
                .multilineTextAlignment(.center)
                .contentTransition(.numericText())
        }
        .padding(.horizontal, max(4, well.width * 0.04))
        .padding(.vertical, max(2, well.height * 0.04))
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .accessibilityElement(children: .combine)
        .accessibilityLabel(objectiveAccessibilityLabel)
    }

    @ViewBuilder
    private func objectiveGlyph(side: CGFloat) -> some View {
        if let kind = game.collectGemKind {
            Image(kind.tokenAssetName(theme: BoardThemeContext.current))
                .renderingMode(.original)
                .resizable()
                .interpolation(.high)
                .scaledToFit()
                .frame(width: side, height: side)
                .accessibilityHidden(true)
        } else {
            hudIcon(HUDScoreCardAsset.iconObjective, side: side, fillGlyph: true)
        }
    }

    private var objectiveAccessibilityLabel: String {
        let label = L10n.tr("game.objective_label")
        return "\(label), \(game.level.goal.detail), \(game.objectiveValueText)"
    }

    private var ribbonFont: CGFloat {
        let well = wellSize(HUDScoreCardWells.layout(for: style).ribbon)
        return min(15, max(10, well.height * 0.58)) * typeScale
    }

    private var labelFont: CGFloat {
        let base: CGFloat
        switch style {
        case .medallions: base = size.width * 0.026
        case .banner: base = size.width * 0.028
        case .stacked: base = size.width * 0.042
        }
        return min(12, max(8, base)) * typeScale
    }

    private var objectiveFont: CGFloat {
        let base: CGFloat
        switch style {
        case .medallions: base = size.width * 0.036
        case .banner: base = size.width * 0.038
        case .stacked: base = size.width * 0.062
        }
        return min(16, max(11, base)) * typeScale
    }

    private var objectiveValueFont: CGFloat {
        min(12, max(9, objectiveFont * 0.78))
    }

    private var objectiveIconSide: CGFloat {
        let well = wellSize(HUDScoreCardWells.layout(for: style).objective)
        return min(well.width * 0.28, well.height * 0.32, 56)
    }
}

private struct HUDScoreMetricWell: View {
    var icon: String
    var title: String
    var value: String
    var cardSize: CGSize
    var wellSize: CGSize
    var circular: Bool
    var typeScale: CGFloat
    var labelSize: CGFloat

    var body: some View {
        VStack(spacing: max(1, wellSize.height * 0.03)) {
            if showsIcon {
                hudIcon(icon, side: iconSide, fillGlyph: true)
            }
            Text(value)
                .font(PlayHUDLayout.cardFont(size: valueSize, weight: .semibold))
                .foregroundStyle(.white)
                .shadow(color: .black.opacity(0.5), radius: 1, y: 1)
                .monospacedDigit()
                .lineLimit(1)
                .minimumScaleFactor(0.55)
                .multilineTextAlignment(.center)
                .contentTransition(.numericText())
            Text(title)
                .font(PlayHUDLayout.cardFont(size: max(8, labelSize), weight: .medium))
                .foregroundStyle(.white.opacity(0.92))
                .lineLimit(1)
                .minimumScaleFactor(0.7)
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(max(2, min(wellSize.width, wellSize.height) * 0.06))
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .modifier(MedallionClip(enabled: circular))
        .accessibilityElement(children: .combine)
        .accessibilityLabel("\(title), \(value)")
    }

    private var showsIcon: Bool {
        PlayHUDLayout.metricShowsIcon(wellSize: wellSize, circular: circular)
    }

    private var digits: Int {
        value.filter(\.isNumber).count
    }

    private var valueSize: CGFloat {
        if circular {
            return PlayHUDLayout.medallionValuePointSize(
                cardWidth: cardSize.width,
                digits: digits,
                dynamicType: typeScale
            )
        }
        return min(22, max(13, min(wellSize.width, wellSize.height) * 0.34)) * typeScale
    }

    private var iconSide: CGFloat {
        min(min(wellSize.width, wellSize.height) * 0.28, 22)
    }
}

private struct MedallionClip: ViewModifier {
    var enabled: Bool

    @ViewBuilder
    func body(content: Content) -> some View {
        if enabled {
            content.clipShape(Circle())
        } else {
            content
        }
    }
}

private func hudIcon(_ name: String, side: CGFloat, fillGlyph: Bool = false) -> some View {
    let scale = fillGlyph ? HUDScoreCardAsset.glyphFillScale(for: name) : 1
    return Image(name)
        .renderingMode(.original)
        .resizable()
        .interpolation(.high)
        .scaledToFit()
        .scaleEffect(scale)
        .frame(width: side, height: side)
        .clipped()
        .accessibilityHidden(true)
}
