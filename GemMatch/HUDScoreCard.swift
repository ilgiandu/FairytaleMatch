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
}

/// Normalized wells measured on the source PNGs, origin top-leading.
enum HUDScoreCardWells {
    struct Layout: Equatable {
        var ribbon: CGRect
        var objective: CGRect
        var moves: CGRect
        var points: CGRect
    }

    static let medallions = Layout(
        ribbon: CGRect(x: 0.352, y: 0.028, width: 0.296, height: 0.158),
        objective: CGRect(x: 0.248, y: 0.318, width: 0.504, height: 0.575),
        moves: CGRect(x: 0.028, y: 0.338, width: 0.188, height: 0.545),
        points: CGRect(x: 0.784, y: 0.338, width: 0.188, height: 0.545)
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

    static func style(forCanvas size: CGSize) -> HUDScoreCardStyle {
        size.width > size.height + 24 ? .stacked : .medallions
    }

    static func landscapeChromeWidth(canvasWidth: CGFloat) -> CGFloat {
        min(landscapeChromeMax, max(landscapeChromeMin, canvasWidth * landscapeChromeFraction))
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
        let base = min(22, max(11, cardWidth * 0.048)) * dynamicType
        if digits >= 5 {
            return base * 0.72
        }
        if digits >= 4 {
            return base * 0.86
        }
        return base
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
                    circular: style == .medallions,
                    typeScale: typeScale,
                    labelSize: labelFont
                )
            }
        }
        .frame(width: size.width, height: size.height)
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
            objectiveCopy(alignment: .leading, showsProgress: true)
            Spacer(minLength: 4)
            objectiveValue
        }
        .padding(.horizontal, compact ? 6 : 8)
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
                .lineLimit(style == .stacked ? 4 : 3)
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
                    .fill(.white.opacity(0.16))
                Capsule()
                    .fill(Color(red: 0.96, green: 0.78, blue: 0.38))
                    .frame(width: max(6, geo.size.width * game.progress))
                    .animation(.easeOut(duration: 0.35), value: game.progress)
            }
        }
        .frame(height: compact ? 4 : 5)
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
            hudIcon(HUDScoreCardAsset.iconObjective, side: side)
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
        let base = style == .medallions ? size.width * 0.038 : size.width * 0.062
        return min(17, max(11, base)) * typeScale
    }

    private var objectiveValueFont: CGFloat {
        let base = style == .medallions ? size.width * 0.042 : size.width * 0.07
        return min(20, max(12, base)) * typeScale
    }

    private var objectiveIconSide: CGFloat {
        if style == .medallions {
            return min(36, max(22, size.height * 0.28))
        }
        return min(56, max(28, size.width * 0.18))
    }
}

private struct HUDScoreMetricWell: View {
    var icon: String
    var title: String
    var value: String
    var cardSize: CGSize
    var circular: Bool
    var typeScale: CGFloat
    var labelSize: CGFloat

    var body: some View {
        VStack(spacing: circular ? 1 : 3) {
            hudIcon(icon, side: iconSide)
            Text(value)
                .font(.system(size: valueSize, weight: .black, design: .rounded))
                .foregroundStyle(.white)
                .shadow(color: .black.opacity(0.5), radius: 1, y: 1)
                .monospacedDigit()
                .lineLimit(1)
                .minimumScaleFactor(0.45)
                .contentTransition(.numericText())
            Text(title.uppercased())
                .font(.system(size: max(8, labelSize - 1), weight: .bold, design: .rounded))
                .foregroundStyle(.white.opacity(0.78))
                .lineLimit(1)
                .minimumScaleFactor(0.6)
        }
        .padding(circular ? 4 : 6)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .accessibilityElement(children: .combine)
        .accessibilityLabel("\(title), \(value)")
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
            return min(cardSize.width * 0.055, cardSize.height * 0.18)
        }
        return min(cardSize.width * 0.16, cardSize.height * 0.07)
    }
}

private func hudIcon(_ name: String, side: CGFloat) -> some View {
    Image(name)
        .renderingMode(.original)
        .resizable()
        .interpolation(.high)
        .scaledToFit()
        .frame(width: side, height: side)
        .accessibilityHidden(true)
}
