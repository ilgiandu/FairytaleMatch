import SwiftUI

struct GemCellView: View {
    let kind: GemKind
    let special: GemSpecial
    let obstacle: CellObstacle
    let isSelected: Bool
    let isHinted: Bool
    let isClearing: Bool
    var isRejected: Bool = false
    var rejectionToken: Int = 0
    var isNewlyCreatedSpecial: Bool = false
    var createdSpecialToken: Int = 0
    var reduceMotion: Bool = false
    @Environment(\.boardTheme) private var boardTheme
    @State private var isPlayingBirthEffect = false

    var body: some View {
        ZStack {
            // Primordial + Shadow Sea trays already include recessed wells.
            if boardTheme != .gems && boardTheme != .marineRelics {
                RoundedRectangle(cornerRadius: 14, style: .continuous)
                    .fill(
                        LinearGradient(
                            colors: wellColors,
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
                    .shadow(
                        color: glow.opacity(isSelected ? 0.75 : (isHinted ? 0.55 : 0.35)),
                        radius: isSelected ? 12 : (isHinted ? 8 : 4),
                        y: 2
                    )
            }

            gemGlyph

            specialOverlay
                .allowsHitTesting(false)

            obstacleOverlay

            if let rim = cellRim {
                RoundedRectangle(cornerRadius: boardTheme == .marineRelics || boardTheme == .gems ? 10 : 14, style: .continuous)
                    .stroke(rim.color, lineWidth: rim.width)
            }
        }
        .scaleEffect(restScale)
        .modifier(
            SpecialBirthModifier(
                isNewlyCreated: isNewlyCreatedSpecial,
                token: createdSpecialToken,
                reduceMotion: reduceMotion,
                glow: glow,
                cornerRadius: cellCornerRadius,
                isPlaying: $isPlayingBirthEffect
            )
        )
        .modifier(ClearPopModifier(isClearing: showsClearingMotion, flash: glow))
        .rotationEffect(.degrees(showsClearingMotion ? 12 : 0))
        .modifier(HintPulseModifier(isActive: isHinted && !showsClearingMotion, reduceMotion: reduceMotion))
        .modifier(
            InvalidSwapRejectModifier(
                isRejected: isRejected && !showsClearingMotion,
                rejectionToken: rejectionToken,
                reduceMotion: reduceMotion,
                cornerRadius: cellCornerRadius
            )
        )
    }

    private var cellCornerRadius: CGFloat {
        boardTheme == .marineRelics || boardTheme == .gems ? 10 : 14
    }

    /// Birth motion wins over a clear flag that arrives in the same step.
    private var showsClearingMotion: Bool {
        isClearing && !isPlayingBirthEffect
    }

    private var restScale: CGFloat {
        MotionPolicy.gemRestScale(theme: boardTheme, isSelected: isSelected, isHinted: isHinted)
    }

    @ViewBuilder
    private var gemGlyph: some View {
        Image(tokenImageName)
            .renderingMode(.original)
            .resizable()
            .scaledToFit()
            .padding(boardTheme == .gems || boardTheme == .marineRelics ? 1.2 : 4)
            .shadow(
                color: .black.opacity(boardTheme == .gems || boardTheme == .marineRelics ? (isSelected ? 0.55 : 0.7) : 0.35),
                radius: boardTheme == .gems || boardTheme == .marineRelics ? (isSelected ? 3 : 1.2) : 1.5,
                y: boardTheme == .gems || boardTheme == .marineRelics ? (isSelected ? 2 : 0.5) : 1
            )
    }

    private var tokenImageName: String {
        switch boardTheme {
        case .gems:
            if case .ice(let remaining) = obstacle {
                return kind.icedGemAssetName(remaining: remaining)
            }
            if case .chain = obstacle {
                return kind.chainedGemAssetName
            }
            switch special {
            case .stripeRow: return kind.stripeRowAssetName
            case .stripeCol: return kind.stripeColAssetName
            case .bomb: return "GemBomb"
            case .none: return kind.gemAssetName
            }
        case .marineRelics:
            if case .ice(let remaining) = obstacle {
                return kind.foamedRelicAssetName(remaining: remaining)
            }
            if case .chain = obstacle {
                return kind.tentacledRelicAssetName
            }
            switch special {
            case .stripeRow: return kind.relicStripeRowAssetName
            case .stripeCol: return kind.relicStripeColAssetName
            case .bomb: return "RelicBomb"
            case .none: return kind.relicAssetName
            }
        }
    }

    @ViewBuilder
    private var obstacleOverlay: some View {
        // Primordial + Shadow Sea bake ice/foam and chain/tentacle into token art.
        EmptyView()
    }

    private var cellRim: (color: Color, width: CGFloat)? {
        if isHinted {
            return (Color.yellow.opacity(0.9), 3)
        }
        if boardTheme == .gems || boardTheme == .marineRelics {
            if isSelected || special != .none {
                return (
                    .white.opacity(isSelected ? (special == .none ? 0.85 : 1) : 0.65),
                    isSelected || special != .none ? 2.8 : 1
                )
            }
            return nil
        }
        return (
            .white.opacity(isSelected ? 0.85 : 0.22),
            isSelected || special != .none ? 2.8 : 1
        )
    }

    @ViewBuilder
    private var specialOverlay: some View {
        // Stripe direction arrows sit on baked special art (gems + relics).
        switch special {
        case .stripeRow:
            StripeDirectionArrows(vertical: false)
        case .stripeCol:
            StripeDirectionArrows(vertical: true)
        case .bomb, .none:
            EmptyView()
        }
    }

    private var wellColors: [Color] {
        switch boardTheme {
        case .gems:
            let tint = kind.swatchColor(theme: .gems)
            return [tint.opacity(0.28), tint.opacity(0.12)]
        case .marineRelics:
            switch kind {
            case .ruby:
                return [Color(red: 0.98, green: 0.58, blue: 0.48), Color(red: 0.75, green: 0.28, blue: 0.32)]
            case .sapphire:
                return [Color(red: 0.92, green: 0.96, blue: 1.0), Color(red: 0.55, green: 0.72, blue: 0.95)]
            case .emerald:
                return [Color(red: 0.35, green: 0.88, blue: 0.82), Color(red: 0.08, green: 0.52, blue: 0.55)]
            case .topaz:
                return [Color(red: 1.0, green: 0.82, blue: 0.42), Color(red: 0.92, green: 0.48, blue: 0.15)]
            case .amethyst:
                return [Color(red: 0.55, green: 0.62, blue: 1.0), Color(red: 0.28, green: 0.32, blue: 0.78)]
            case .amber:
                return [Color(red: 0.55, green: 0.82, blue: 0.92), Color(red: 0.2, green: 0.48, blue: 0.68)]
            }
        }
    }

    private var glow: Color {
        kind.swatchColor(theme: boardTheme)
    }
}

/// High-contrast direction marks so striped specials read as row vs column clears.
private struct StripeDirectionArrows: View {
    let vertical: Bool

    var body: some View {
        Group {
            if vertical {
                VStack {
                    arrow
                    Spacer(minLength: 0)
                    arrow.rotationEffect(.degrees(180))
                }
            } else {
                HStack {
                    arrow.rotationEffect(.degrees(-90))
                    Spacer(minLength: 0)
                    arrow.rotationEffect(.degrees(90))
                }
            }
        }
        .padding(1)
    }

    private var arrow: some View {
        Image(systemName: "arrowtriangle.up.fill")
            .font(.system(size: 10, weight: .black))
            .foregroundStyle(
                LinearGradient(
                    colors: [.white, Color(red: 1.0, green: 0.92, blue: 0.45)],
                    startPoint: .top,
                    endPoint: .bottom
                )
            )
            .shadow(color: .black.opacity(0.95), radius: 0, y: 1)
            .shadow(color: .black.opacity(0.8), radius: 1.2)
    }
}

/// Elastic pop, expanding glow ring, and a short white flash when a match creates a special.
private struct SpecialBirthModifier: ViewModifier {
    let isNewlyCreated: Bool
    let token: Int
    let reduceMotion: Bool
    let glow: Color
    let cornerRadius: CGFloat
    @Binding var isPlaying: Bool

    @State private var popScale: CGFloat = 1
    @State private var ringProgress: CGFloat = 0
    @State private var flashOpacity: Double = 0
    @State private var showsStaticHighlight = false
    @State private var lastPlayedToken = 0
    @State private var playGeneration = 0

    func body(content: Content) -> some View {
        content
            .scaleEffect(popScale)
            .overlay {
                if flashOpacity > 0 {
                    RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                        .fill(Color.white.opacity(flashOpacity))
                        .blendMode(.plusLighter)
                        .padding(2)
                        .allowsHitTesting(false)
                }
            }
            .overlay {
                if ringProgress > 0 {
                    Circle()
                        .stroke(glow.opacity(0.95), lineWidth: 3)
                        .scaleEffect(
                            MotionPolicy.specialBirthRingStartScale
                                + (MotionPolicy.specialBirthRingEndScale - MotionPolicy.specialBirthRingStartScale) * ringProgress
                        )
                        .opacity(Double(max(0, 1 - ringProgress)))
                        .allowsHitTesting(false)
                }
            }
            .overlay {
                if showsStaticHighlight {
                    RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                        .stroke(glow.opacity(0.95), lineWidth: 3)
                        .allowsHitTesting(false)
                }
            }
            .onChange(of: token) { _, newToken in
                handleToken(newToken)
            }
            .onChange(of: isNewlyCreated) { _, created in
                if created {
                    playIfNeeded(token)
                }
            }
            .onChange(of: reduceMotion) { _, _ in
                if isPlaying {
                    playGeneration += 1
                    startEffect()
                }
            }
            .onAppear {
                playIfNeeded(token)
            }
    }

    private func handleToken(_ newToken: Int) {
        if newToken == 0 {
            resetEffect()
            lastPlayedToken = 0
            return
        }
        playIfNeeded(newToken)
    }

    private func playIfNeeded(_ newToken: Int) {
        guard isNewlyCreated, newToken > 0, newToken != lastPlayedToken else { return }
        lastPlayedToken = newToken
        startEffect()
    }

    private func startEffect() {
        playGeneration += 1
        let generation = playGeneration
        isPlaying = true
        resetVisuals()

        if MotionPolicy.showsSpecialBirthStaticHighlight(reduceMotion: reduceMotion) {
            showsStaticHighlight = true
        } else {
            if let rise = MotionPolicy.specialBirthPopRiseAnimation(reduceMotion: reduceMotion) {
                withAnimation(rise) {
                    popScale = MotionPolicy.specialBirthPopScale(isRising: true, reduceMotion: reduceMotion)
                }
            }
            if let flash = MotionPolicy.specialBirthFlashAnimation(reduceMotion: reduceMotion) {
                flashOpacity = MotionPolicy.specialBirthFlashPeakOpacity
                withAnimation(flash) {
                    flashOpacity = 0
                }
            }
            if let ring = MotionPolicy.specialBirthRingAnimation(reduceMotion: reduceMotion) {
                ringProgress = 0.001
                withAnimation(ring) {
                    ringProgress = 1
                }
            }
            DispatchQueue.main.asyncAfter(deadline: .now() + MotionPolicy.specialBirthPopRiseDuration) {
                guard generation == playGeneration else { return }
                if let settle = MotionPolicy.specialBirthPopSettleAnimation(reduceMotion: reduceMotion) {
                    withAnimation(settle) {
                        popScale = 1
                    }
                } else {
                    popScale = 1
                }
            }
        }

        let duration = MotionPolicy.specialBirthEffectDuration(reduceMotion: reduceMotion)
        DispatchQueue.main.asyncAfter(deadline: .now() + duration) {
            guard generation == playGeneration else { return }
            resetEffect()
        }
    }

    private func resetEffect() {
        playGeneration += 1
        isPlaying = false
        resetVisuals()
    }

    private func resetVisuals() {
        var transaction = Transaction()
        transaction.disablesAnimations = true
        withTransaction(transaction) {
            popScale = 1
            ringProgress = 0
            flashOpacity = 0
            showsStaticHighlight = false
        }
    }
}

/// Soft pulse while idle-hint tiles are highlighted.
private struct HintPulseModifier: ViewModifier {
    let isActive: Bool
    let reduceMotion: Bool
    @State private var pulsed = false

    func body(content: Content) -> some View {
        content
            .opacity(MotionPolicy.hintOpacity(isActive: isActive, pulsed: pulsed, reduceMotion: reduceMotion))
            .onChange(of: isActive) { _, _ in
                syncPulse()
            }
            .onChange(of: reduceMotion) { _, _ in
                syncPulse()
            }
            .onAppear {
                syncPulse()
            }
    }

    private func syncPulse() {
        stopPulse()
        guard isActive, let animation = MotionPolicy.hintPulseAnimation(reduceMotion: reduceMotion) else {
            return
        }
        withAnimation(animation) {
            pulsed = true
        }
    }

    private func stopPulse() {
        var transaction = Transaction()
        transaction.disablesAnimations = true
        withTransaction(transaction) {
            pulsed = false
        }
    }
}

/// Horizontal reject shake, or a static rim when Reduce Motion is on. Does not change grid position.
private struct InvalidSwapRejectModifier: ViewModifier {
    let isRejected: Bool
    let rejectionToken: Int
    let reduceMotion: Bool
    let cornerRadius: CGFloat
    @State private var shakeProgress: CGFloat = 0

    func body(content: Content) -> some View {
        content
            .offset(
                x: MotionPolicy.invalidSwapShakeOffset(
                    progress: shakeProgress,
                    isRejected: isRejected,
                    reduceMotion: reduceMotion
                )
            )
            .overlay {
                if MotionPolicy.showsInvalidSwapHighlight(isRejected: isRejected, reduceMotion: reduceMotion) {
                    RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                        .stroke(Color.orange.opacity(0.95), lineWidth: 2.6)
                        .allowsHitTesting(false)
                }
            }
            .onChange(of: rejectionToken) { _, _ in
                playShakeIfNeeded()
            }
            .onChange(of: isRejected) { _, rejected in
                if !rejected {
                    resetShake()
                }
            }
            .onChange(of: reduceMotion) { _, reduced in
                if reduced {
                    resetShake()
                } else {
                    playShakeIfNeeded()
                }
            }
    }

    private func playShakeIfNeeded() {
        resetShake()
        guard isRejected, let animation = MotionPolicy.invalidSwapShakeAnimation(reduceMotion: reduceMotion) else {
            return
        }
        withAnimation(animation) {
            shakeProgress = 1
        }
    }

    private func resetShake() {
        var transaction = Transaction()
        transaction.disablesAnimations = true
        withTransaction(transaction) {
            shakeProgress = 0
        }
    }
}

/// Simple curling tentacle for Mare d'Ombra chain-equivalent.
private struct TentacleGlyph: View {
    var body: some View {
        Canvas { context, size in
            let w = size.width
            let h = size.height
            var path = Path()
            path.move(to: CGPoint(x: w * 0.55, y: h * 0.08))
            path.addCurve(
                to: CGPoint(x: w * 0.35, y: h * 0.55),
                control1: CGPoint(x: w * 0.85, y: h * 0.22),
                control2: CGPoint(x: w * 0.15, y: h * 0.32)
            )
            path.addCurve(
                to: CGPoint(x: w * 0.62, y: h * 0.92),
                control1: CGPoint(x: w * 0.55, y: h * 0.72),
                control2: CGPoint(x: w * 0.85, y: h * 0.78)
            )
            context.stroke(
                path,
                with: .foreground,
                style: StrokeStyle(lineWidth: max(2.2, w * 0.18), lineCap: .round, lineJoin: .round)
            )
            // suction cups
            for t in [0.25, 0.45, 0.65] as [CGFloat] {
                let y = h * (0.2 + t * 0.55)
                let x = w * (0.35 + t * 0.15)
                let cup = Path(ellipseIn: CGRect(x: x - 1.5, y: y - 1.5, width: 3, height: 3))
                context.fill(cup, with: .foreground)
            }
        }
    }
}

struct StoneCellView: View {
    let remaining: Int
    var theme: BoardTheme = .gems

    var body: some View {
        Group {
            if theme == .gems {
                Image(remaining <= 1 ? "ObstacleStoneCracked" : "ObstacleStone")
                    .resizable()
                    .scaledToFit()
                    .padding(1)
                    .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
            } else {
                Image(remaining <= 1 ? "ObstacleCoralCracked" : "ObstacleCoral")
                    .renderingMode(.original)
                    .resizable()
                    .scaledToFit()
                    .padding(1)
                    .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
            }
        }
        .allowsHitTesting(false)
    }

    private var legacyStone: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .fill(
                    LinearGradient(
                        colors: [
                            Color(red: 1.0, green: 0.45, blue: 0.48),
                            Color(red: 0.72, green: 0.18, blue: 0.35),
                            Color(red: 0.95, green: 0.55, blue: 0.35)
                        ],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                )
            Image(systemName: "leaf.fill")
                .font(.system(size: 16, weight: .bold))
                .foregroundStyle(.white.opacity(0.85))
                .rotationEffect(.degrees(-18))
            Text("\(remaining)")
                .font(.system(size: 11, weight: .black, design: .serif))
                .foregroundStyle(.white)
                .monospacedDigit()
                .padding(4)
                .background(Color.black.opacity(0.35), in: Circle())
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topTrailing)
                .padding(4)
        }
    }
}
