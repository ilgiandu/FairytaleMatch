import SwiftUI

/// Score card chrome for play: medallions in portrait, stacked wells in landscape.
enum HUDScoreCardStyle: Equatable {
    /// HUDCardC: combo ribbon, side medallions, central objective.
    case medallions
    /// HUDCardB: combo ribbon, large objective, moves and points below.
    case stacked

    var assetName: String {
        switch self {
        case .medallions: return HUDScoreCardAsset.cardC
        case .stacked: return HUDScoreCardAsset.cardB
        }
    }

    var sourceSize: CGSize {
        switch self {
        case .medallions: return HUDScoreCardAsset.cardCSize
        case .stacked: return HUDScoreCardAsset.cardBSize
        }
    }

    var aspectRatio: CGFloat {
        sourceSize.width / sourceSize.height
    }
}

enum HUDScoreCardAsset {
    static let cardC = "HUDCardC"
    static let cardB = "HUDCardB"
    static let iconObjective = "IconObjective"
    static let iconMoves = "IconMoves"
    static let iconPoints = "IconPoints"

    static let cardCSize = CGSize(width: 2150, height: 647)
    static let cardBSize = CGSize(width: 926, height: 1797)

    static let allCards: [String] = [cardC, cardB]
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

/// Normalized wells measured on the source PNGs, origin top-leading.
/// Medallion and objective wells stay inside the painted safe areas.
enum HUDScoreCardWells {
    struct Layout: Equatable {
        var ribbon: CGRect
        var objective: CGRect
        var moves: CGRect
        var points: CGRect
    }

    static let medallions = Layout(
        ribbon: CGRect(x: 0.352, y: 0.028, width: 0.296, height: 0.158),
        objective: CGRect(x: 0.252, y: 0.248, width: 0.496, height: 0.448),
        moves: CGRect(x: 0.046, y: 0.338, width: 0.142, height: 0.452),
        points: CGRect(x: 0.812, y: 0.338, width: 0.142, height: 0.452)
    )

    static let stacked = Layout(
        ribbon: CGRect(x: 0.198, y: 0.012, width: 0.604, height: 0.062),
        objective: CGRect(x: 0.092, y: 0.112, width: 0.816, height: 0.492),
        moves: CGRect(x: 0.092, y: 0.698, width: 0.372, height: 0.214),
        points: CGRect(x: 0.536, y: 0.698, width: 0.372, height: 0.214)
    )

    static func layout(for style: HUDScoreCardStyle) -> Layout {
        switch style {
        case .medallions: return medallions
        case .stacked: return stacked
        }
    }
}

/// Play chrome sizes. Combo text never participates in these measurements.
enum PlayHUDLayout {
    static let portraitHorizontalPadding: CGFloat = 10
    static let portraitCardMaxHeight: CGFloat = 136
    static let landscapeChromeMin: CGFloat = 260
    static let landscapeChromeMax: CGFloat = 380
    static let landscapeChromeFraction: CGFloat = 0.36
    static let landscapeClassicMaxHeight: CGFloat = 480
    static let landscapeClassicMaxWidth: CGFloat = 900
    static let landscapeHeaderStackedHeight: CGFloat = 92
    static let landscapeHeaderInlineHeight: CGFloat = 48
    static let landscapeBoosterHeight: CGFloat = 78
    static let landscapePlayVerticalPadding: CGFloat = 16

    static func style(forCanvas size: CGSize) -> HUDScoreCardStyle {
        size.width > size.height + 24 ? .stacked : .medallions
    }

    /// Short, relatively narrow landscape canvases are classic iPhone play.
    /// Duo open landscape stays on the existing chrome metrics.
    static func usesCompactLandscapeChrome(forCanvas size: CGSize) -> Bool {
        style(forCanvas: size) == .stacked
            && size.height < landscapeClassicMaxHeight
            && size.width < landscapeClassicMaxWidth
    }

    static func landscapeChromeWidth(canvasWidth: CGFloat) -> CGFloat {
        min(landscapeChromeMax, max(landscapeChromeMin, canvasWidth * landscapeChromeFraction))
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

    static func portraitCardSize(canvasWidth: CGFloat) -> CGSize {
        let aspect = HUDScoreCardStyle.medallions.aspectRatio
        var width = max(120, canvasWidth - portraitHorizontalPadding * 2)
        var height = width / aspect
        if height > portraitCardMaxHeight {
            height = portraitCardMaxHeight
            width = height * aspect
        }
        return CGSize(width: width, height: height)
    }

    /// Fits HUDCardB in the landscape chrome slot under the header and above the boosters.
    static func landscapeCardSize(chromeWidth: CGFloat, availableHeight: CGFloat) -> CGSize {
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

    static func landscapeCardSize(canvas: CGSize) -> CGSize {
        landscapeCardSize(
            chromeWidth: landscapeChromeWidth(canvasWidth: canvas.width),
            availableHeight: landscapeAvailableCardHeight(canvas: canvas)
        )
    }

    static func portraitBoardSide(
        canvas: CGSize,
        compact: Bool,
        headerHeight: CGFloat,
        boosterHeight: CGFloat
    ) -> CGFloat {
        let card = portraitCardSize(canvasWidth: canvas.width)
        let spacing: CGFloat = compact ? 4 : 8
        let top: CGFloat = compact ? 2 : 6
        let bottom: CGFloat = compact ? 4 : 8
        let chrome = top + bottom + headerHeight + card.height + boosterHeight + spacing * 3
        let remaining = canvas.height - chrome
        let widthLimit = canvas.width - portraitHorizontalPadding * 2
        return max(120, min(widthLimit, remaining))
    }

    static func landscapeBoardSide(canvas: CGSize) -> CGFloat {
        let chrome = landscapeChromeWidth(canvasWidth: canvas.width)
        return max(120, min(canvas.height - 16, canvas.width - chrome - 28))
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
        if style(forCanvas: canvas) == .stacked {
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

    static func medallionShowsIcon(wellSide: CGFloat) -> Bool {
        wellSide >= 44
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
                    .font(.system(size: ribbonFont, weight: .bold, design: .rounded))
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
        Group {
            if style == .medallions {
                medallionObjective
            } else {
                stackedObjective
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .accessibilityElement(children: .combine)
        .accessibilityLabel(objectiveAccessibilityLabel)
    }

    private var medallionObjective: some View {
        HStack(alignment: .center, spacing: compact ? 6 : 8) {
            objectiveGlyph(side: objectiveIconSide)
            VStack(alignment: .leading, spacing: 3) {
                Text(L10n.tr("game.objective_label"))
                    .font(.system(size: max(8, labelFont - 1), weight: .heavy, design: .rounded))
                    .foregroundStyle(Color(red: 0.96, green: 0.78, blue: 0.38))
                    .tracking(0.4)
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)

                HStack(alignment: .firstTextBaseline, spacing: 6) {
                    Text(game.level.goal.detail)
                        .font(.system(size: objectiveFont, weight: .black, design: .rounded))
                        .foregroundStyle(.white)
                        .shadow(color: .black.opacity(0.45), radius: 1, y: 1)
                        .multilineTextAlignment(.leading)
                        .lineLimit(2)
                        .minimumScaleFactor(0.74)
                        .fixedSize(horizontal: false, vertical: true)

                    objectiveValue
                }

                progressTrack
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .padding(.horizontal, compact ? 6 : 8)
        .padding(.vertical, 3)
    }

    private var stackedObjective: some View {
        VStack(spacing: compact ? 4 : 8) {
            objectiveGlyph(side: objectiveIconSide * 1.15)
            objectiveCopy(alignment: .center, showsProgress: false)
            objectiveValue
            progressTrack
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 8)
    }

    private func objectiveCopy(alignment: HorizontalAlignment, showsProgress: Bool) -> some View {
        VStack(alignment: alignment, spacing: 2) {
            Text(L10n.tr("game.objective_label"))
                .font(.system(size: labelFont, weight: .heavy, design: .rounded))
                .foregroundStyle(Color(red: 0.96, green: 0.78, blue: 0.38))
                .tracking(0.5)
                .lineLimit(1)
                .minimumScaleFactor(0.7)

            Text(game.level.goal.detail)
                .font(.system(size: objectiveFont, weight: .black, design: .rounded))
                .foregroundStyle(.white)
                .shadow(color: .black.opacity(0.45), radius: 1, y: 1)
                .multilineTextAlignment(alignment == .leading ? .leading : .center)
                .lineLimit(style == .stacked ? 4 : 2)
                .minimumScaleFactor(0.62)
                .fixedSize(horizontal: false, vertical: true)

            if showsProgress {
                progressTrack
            }
        }
        .frame(maxWidth: .infinity, alignment: alignment == .leading ? .leading : .center)
    }

    private var objectiveValue: some View {
        Text(game.objectiveValueText)
            .font(.system(size: objectiveValueFont, weight: .black, design: .rounded))
            .foregroundStyle(.white)
            .shadow(color: .black.opacity(0.45), radius: 1, y: 1)
            .monospacedDigit()
            .lineLimit(1)
            .minimumScaleFactor(0.55)
            .contentTransition(.numericText())
            .layoutPriority(1)
    }

    private var progressTrack: some View {
        GeometryReader { geo in
            ZStack(alignment: .leading) {
                Capsule()
                    .fill(.white.opacity(0.28))
                Capsule()
                    .fill(Color(red: 0.96, green: 0.78, blue: 0.38))
                    .frame(width: max(8, geo.size.width * game.progress))
                    .animation(.easeOut(duration: 0.35), value: game.progress)
            }
        }
        .frame(height: style == .medallions ? 6 : (compact ? 5 : 6))
        .accessibilityHidden(true)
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
        let base = style == .medallions ? size.width * 0.032 : size.width * 0.055
        return min(15, max(10, base)) * typeScale
    }

    private var labelFont: CGFloat {
        let base = style == .medallions ? size.width * 0.026 : size.width * 0.042
        return min(12, max(8, base)) * typeScale
    }

    private var objectiveFont: CGFloat {
        let base = style == .medallions ? size.width * 0.036 : size.width * 0.062
        return min(16, max(11, base)) * typeScale
    }

    private var objectiveValueFont: CGFloat {
        let base = style == .medallions ? size.width * 0.040 : size.width * 0.07
        return min(18, max(12, base)) * typeScale
    }

    private var objectiveIconSide: CGFloat {
        if style == .medallions {
            return min(40, max(28, size.height * 0.34))
        }
        return min(56, max(28, size.width * 0.18))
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
        VStack(spacing: circular ? 1 : 3) {
            if showsIcon {
                hudIcon(icon, side: iconSide, fillGlyph: true)
            }
            Text(value)
                .font(.system(size: valueSize, weight: .black, design: .rounded))
                .foregroundStyle(.white)
                .shadow(color: .black.opacity(0.5), radius: 1, y: 1)
                .monospacedDigit()
                .lineLimit(1)
                .minimumScaleFactor(0.45)
                .contentTransition(.numericText())
            Text(title.uppercased())
                .font(.system(size: max(8, labelSize - (circular ? 0 : 1)), weight: .bold, design: .rounded))
                .foregroundStyle(.white.opacity(0.92))
                .lineLimit(1)
                .minimumScaleFactor(0.75)
                .allowsTightening(true)
        }
        .padding(circular ? 2 : 6)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .modifier(MedallionClip(enabled: circular))
        .accessibilityElement(children: .combine)
        .accessibilityLabel("\(title), \(value)")
    }

    private var wellSide: CGFloat {
        min(wellSize.width, wellSize.height)
    }

    private var showsIcon: Bool {
        if circular {
            return PlayHUDLayout.medallionShowsIcon(wellSide: wellSide)
        }
        return true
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
        return min(20, max(12, cardSize.width * 0.078)) * typeScale
    }

    private var iconSide: CGFloat {
        if circular {
            return min(wellSide * 0.30, 18)
        }
        return min(cardSize.width * 0.16, cardSize.height * 0.07)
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
