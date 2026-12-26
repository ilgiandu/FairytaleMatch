import SwiftUI

struct GamePlayView: View {
    @Bindable var game: Match3Game
    @Bindable var progress: LevelProgressStore
    let onBack: () -> Void
    let onCleared: (_ levelID: Int, _ stars: Int) -> Void
    var onNoLives: (() -> Void)? = nil

    @State private var showColorPicker = false
    @State private var boosterToast: String?
    @State private var activeObstacleTip: ObstacleTipKind?
    @State private var didConsumeLifeForCurrentLoss = false
    @State private var showRestartConfirm = false
    @State private var showQuitConfirm = false
    @State private var showVictoryActions = false
    @State private var victoryCeremonyCompleted = false
    @State private var victoryOverlayVisible = false
    @State private var victoryBoardGlow = false
    @State private var victoryStarsFinished = false
    @State private var displayedVictoryScore = 0
    @State private var victorySequenceGeneration = 0
    @State private var victoryChromeHoldScheduled = false
    @State private var lossOverlayVisible = false
    @State private var lossBoardDimmed = false
    @State private var lossActionsVisible = false
    @State private var lossSequenceCompleted = false
    @State private var lossSequenceGeneration = 0
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var usedRewardedContinue = false
    @State private var isShowingRewardedAd = false
    @State private var isShowingInterstitial = false
    @State private var pendingReviewPrompt = false
    @State private var showReviewPrompt = false
    @State private var pendingATTPrompt = false
    @State private var showATTPrePrompt = false

    var body: some View {
        ZStack {
            GeometryReader { geo in
                playStage(in: geo)
                    .frame(width: geo.size.width, height: geo.size.height, alignment: .top)
            }

            if (game.isWon && victoryOverlayVisible) || (game.isLost && lossOverlayVisible) {
                endOverlay
            }

            if game.isWon, !victoryCeremonyCompleted {
                Color.clear
                    .contentShape(Rectangle())
                    .ignoresSafeArea()
                    .onTapGesture(perform: skipVictorySequence)
            }

            if game.isLost, !lossSequenceCompleted, !lossOverlayVisible {
                Color.clear
                    .contentShape(Rectangle())
                    .ignoresSafeArea()
                    .onTapGesture(perform: skipLossSequence)
            }

            if showColorPicker {
                colorPickerOverlay
            }

            if let activeObstacleTip {
                ObstacleTipOverlay(tip: activeObstacleTip, theme: BoardTheme.forAdventure(game.level.adventureId)) {
                    progress.markObstacleTipSeen(activeObstacleTip, adventureID: game.level.adventureId)
                    withAnimation(.easeOut(duration: 0.2)) {
                        self.activeObstacleTip = progress.nextUnseenObstacleTip(for: game.level)
                    }
                }
            }

            if showATTPrePrompt {
                ATTPrePromptOverlay(
                    onContinue: {
                        withAnimation(.easeOut(duration: 0.2)) { showATTPrePrompt = false }
                        Task { await AdMobTrackingAuthorization.requestIfNeeded() }
                    },
                    onLater: {
                        withAnimation(.easeOut(duration: 0.2)) { showATTPrePrompt = false }
                    }
                )
                .zIndex(41)
            }

            if showReviewPrompt {
                AppReviewPromptOverlay(
                    onRate: {
                        AppReviewPromptStore.shared.userChoseRate()
                        withAnimation(.easeOut(duration: 0.2)) { showReviewPrompt = false }
                    },
                    onLater: {
                        AppReviewPromptStore.shared.userChoseLater()
                        withAnimation(.easeOut(duration: 0.2)) { showReviewPrompt = false }
                    },
                    onDecline: {
                        AppReviewPromptStore.shared.userChoseDecline()
                        withAnimation(.easeOut(duration: 0.2)) { showReviewPrompt = false }
                    }
                )
                .zIndex(40)
            }

            if let boosterToast {
                VStack {
                    Spacer()
                    Text(boosterToast)
                        .font(.system(size: 14, weight: .bold, design: .rounded))
                        .foregroundStyle(.white)
                        .padding(.horizontal, 16)
                        .padding(.vertical, 10)
                        .background(.black.opacity(0.7), in: Capsule())
                        .padding(.bottom, 28)
                }
                .transition(.opacity)
            }
        }
        .background { playBackdrop }
        .onAppear {
            AdMobAdsService.shared.preloadAll()
            if activeObstacleTip == nil {
                activeObstacleTip = progress.nextUnseenObstacleTip(for: game.level)
            }
            applyDebugLaunchOverlay()
        }
        .onChange(of: game.hasStartedAttempt) { _, started in
            if started {
                progress.markActiveAttempt()
            }
        }
        .onChange(of: game.level.id) { _, _ in
            activeObstacleTip = progress.nextUnseenObstacleTip(for: game.level)
            didConsumeLifeForCurrentLoss = false
            showVictoryActions = false
            victoryCeremonyCompleted = false
            resetVictoryPresentation()
            resetLossPresentation()
            usedRewardedContinue = false
            pendingReviewPrompt = false
            showReviewPrompt = false
            pendingATTPrompt = false
            showATTPrePrompt = false
        }
        .onChange(of: game.isWon) { _, won in
            if won {
                progress.clearActiveAttempt()
                #if DEBUG
                if ProcessInfo.processInfo.arguments.contains("-gmWin") {
                    victoryCeremonyCompleted = true
                    victoryOverlayVisible = true
                    victoryStarsFinished = true
                    displayedVictoryScore = game.score
                    showVictoryActions = true
                    return
                }
                #endif
                showVictoryActions = false
                victoryCeremonyCompleted = false
                pendingReviewPrompt = AppReviewPromptStore.shared.registerWinAndShouldPrompt()
                onCleared(game.level.id, game.earnedStars)
                pendingATTPrompt = AdTrackingPromptStore.shouldOfferAfterWin(progress: progress)
                startVictoryPresentation()
            } else {
                showVictoryActions = false
                victoryCeremonyCompleted = false
                resetVictoryPresentation()
            }
        }
        .onChange(of: showVictoryActions) { _, show in
            guard show else { return }
            if pendingATTPrompt, !showATTPrePrompt {
                pendingATTPrompt = false
                withAnimation(.easeOut(duration: 0.25)) {
                    showATTPrePrompt = true
                }
                return
            }
            guard pendingReviewPrompt, !showReviewPrompt else { return }
            pendingReviewPrompt = false
            AppReviewPromptStore.shared.markPromptPresented()
            withAnimation(.easeOut(duration: 0.25)) {
                showReviewPrompt = true
            }
        }
        .onChange(of: game.isLost) { _, lost in
            if lost {
                #if DEBUG
                if ProcessInfo.processInfo.arguments.contains("-gmLose") {
                    lossBoardDimmed = !reduceMotion
                    lossOverlayVisible = true
                    lossActionsVisible = true
                    lossSequenceCompleted = true
                    return
                }
                #endif
                startLossPresentation()
            } else {
                didConsumeLifeForCurrentLoss = false
                resetLossPresentation()
            }
        }
        .alert(L10n.tr("alert.restart.title"), isPresented: $showRestartConfirm) {
            Button(L10n.tr("alert.restart.cancel"), role: .cancel) {}
            Button(L10n.tr("alert.restart.confirm"), role: .destructive) {
                confirmRestartWithLife()
            }
        } message: {
            Text(L10n.trf("alert.restart.message", progress.lives, LevelProgressStore.maxLives))
        }
        .alert(L10n.tr("alert.quit.title"), isPresented: $showQuitConfirm) {
            Button(L10n.tr("alert.quit.cancel"), role: .cancel) {}
            Button(L10n.tr("alert.quit.confirm"), role: .destructive) {
                confirmQuitWithLife()
            }
        } message: {
            Text(L10n.trf("alert.quit.message", progress.lives, LevelProgressStore.maxLives))
        }
    }

    /// Portrait keeps the board under the objective. A wide or folded display puts the board
    /// and the controls on opposite sides so the grid stays large and clear of the hinge.
    @ViewBuilder
    private func playStage(in geo: GeometryProxy) -> some View {
        let wide = geo.size.width > geo.size.height + 24
        if #available(iOS 27.1, *), let fold = DuoFoldPanes.resolve(in: geo), fold.axis == .horizontal {
            horizontalFoldPlay(fold: fold, geo: geo)
        } else if #available(iOS 27.1, *), wide || DuoPlaySpace.hasActiveDivision(geo) {
            foldSplitPlay(safeTrailing: geo.safeAreaInsets.trailing)
        } else if wide {
            widePlay(in: geo)
        } else {
            tallPlay(compact: geo.size.height < 720, safeTrailing: geo.safeAreaInsets.trailing)
        }
    }

    @available(iOS 27.1, *)
    private func foldSplitPlay(safeTrailing: CGFloat) -> some View {
        ArrangementView {
            GameBoardView(game: game, celebratesWin: victoryBoardGlow, mournsLoss: lossBoardDimmed)
                .padding(6)
                .splitArrangementLayoutRatio(
                    minHorizontal: 0.46,
                    idealHorizontal: 0.56,
                    maxHorizontal: 0.64,
                    minVertical: 0.48,
                    idealVertical: 0.62,
                    maxVertical: 0.74
                )
        } secondary: {
            sideChrome(safeTrailing: safeTrailing)
                .splitArrangementLayoutSize(minWidth: 280, idealWidth: 360, maxWidth: 440)
        }
        .arrangementViewStyle(.split)
    }

    @available(iOS 27.1, *)
    private func horizontalFoldPlay(fold: DuoFoldPanes, geo: GeometryProxy) -> some View {
        let boardSide = max(120, min(fold.first.width - 28, fold.first.height - 16))
        return DuoPaneSplit(fold: fold) {
            GameBoardView(game: game, celebratesWin: victoryBoardGlow, mournsLoss: lossBoardDimmed)
                .frame(width: boardSide, height: boardSide)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
        } second: {
            VStack(spacing: 8) {
                header(stackedTitle: true)
                objectivePanel(compact: true)
                comboBannerSlot
                Spacer(minLength: 4)
                boosterBar(compact: true)
            }
            .padding(.horizontal, 12)
            .padding(.top, 8)
            .padding(.bottom, 10)
        }
        .frame(width: geo.size.width, height: geo.size.height)
    }

    private func widePlay(in geo: GeometryProxy) -> some View {
        let chrome = min(380, max(260, geo.size.width * 0.36))
        let boardSide = max(120, min(geo.size.height - 16, geo.size.width - chrome - 28))
        return HStack(spacing: 12) {
            Spacer(minLength: 0)
            GameBoardView(game: game, celebratesWin: victoryBoardGlow, mournsLoss: lossBoardDimmed)
                .frame(width: boardSide, height: boardSide)
            sideChrome(safeTrailing: geo.safeAreaInsets.trailing)
                .frame(width: chrome)
            Spacer(minLength: 0)
        }
        .padding(.vertical, 8)
    }

    private func tallPlay(compact: Bool, safeTrailing: CGFloat) -> some View {
        VStack(spacing: compact ? 4 : 8) {
            header
                .padding(.trailing, safeTrailing > 20 ? 6 : 0)
            objectivePanel(compact: compact)
            if !compact || game.lastMessage != nil {
                comboBannerSlot
            }
            GameBoardView(game: game, celebratesWin: victoryBoardGlow, mournsLoss: lossBoardDimmed)
                .layoutPriority(1)
            boosterBar(compact: compact)
        }
        .padding(.horizontal, 10)
        .padding(.top, compact ? 2 : 6)
        .padding(.bottom, compact ? 4 : 8)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
    }

    private func sideChrome(safeTrailing: CGFloat) -> some View {
        VStack(spacing: 10) {
            header(stackedTitle: true)
            objectivePanel()
            comboBannerSlot
            Spacer(minLength: 8)
            boosterBar()
        }
        .padding(.top, 8)
        .padding(.bottom, 12)
        .padding(.leading, 8)
        .padding(.trailing, max(16, safeTrailing + 8))
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
    }

    private var header: some View {
        header(stackedTitle: false)
    }

    private func header(stackedTitle: Bool) -> some View {
        VStack(alignment: .leading, spacing: stackedTitle ? 8 : 0) {
            HStack(spacing: 12) {
                Button(action: requestQuit) {
                    Image(systemName: "chevron.left")
                        .font(.system(size: 17, weight: .bold))
                        .foregroundStyle(.white)
                        .frame(width: 44, height: 44)
                        .background(.white.opacity(0.12), in: Circle())
                }
                .buttonStyle(PressedButtonStyle())
                .accessibilityLabel(L10n.tr("a11y.back_map"))

                if !stackedTitle {
                    titleBlock
                }

                Spacer(minLength: 8)

                LivesBadge(progress: progress, compact: true)

                Button {
                    requestBoardReset()
                } label: {
                    Image(systemName: "arrow.clockwise")
                        .font(.system(size: 18, weight: .bold))
                        .foregroundStyle(.white)
                        .frame(width: 44, height: 44)
                        .background(.white.opacity(0.12), in: Circle())
                }
                .buttonStyle(PressedButtonStyle())
                .accessibilityLabel(L10n.tr("a11y.restart_life"))
                .disabled(game.isBusy || game.isWon || game.isLost)
                .opacity(game.isBusy || game.isWon || game.isLost ? 0.35 : 1)
            }

            if stackedTitle {
                titleBlock
            }
        }
    }

    private var titleBlock: some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(headerLevelLabel)
                .font(.system(size: 13, weight: .bold, design: .rounded))
                .foregroundStyle(.white.opacity(0.55))
            Text(game.level.title)
                .font(.system(size: 22, weight: .black, design: .rounded))
                .foregroundStyle(.white)
                .lineLimit(2)
                .minimumScaleFactor(0.75)
                .fixedSize(horizontal: false, vertical: true)
        }
        .layoutPriority(1)
    }

    @ViewBuilder
    private var playBackdrop: some View {
        let theme = BoardTheme.forAdventure(game.level.adventureId)
        if theme == .gems || theme == .marineRelics {
            GeometryReader { geo in
                Image(theme == .gems ? "PlayScenePrimordial" : "PlaySceneShadowSea")
                    .resizable()
                    .scaledToFill()
                    .frame(width: geo.size.width, height: geo.size.height)
                    .clipped()
                    .overlay {
                        LinearGradient(
                            colors: [
                                Color.black.opacity(0.28),
                                Color.black.opacity(0.12),
                                Color.black.opacity(0.35)
                            ],
                            startPoint: .top,
                            endPoint: .bottom
                        )
                    }
            }
            .ignoresSafeArea()
            .allowsHitTesting(false)
        }
    }

    private func objectivePanel(compact: Bool = false) -> some View {
        VStack(spacing: compact ? 8 : 12) {
            HStack(alignment: .center, spacing: 12) {
                ZStack {
                    Circle()
                        .fill(
                            LinearGradient(
                                colors: objectiveAccentColors,
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            )
                        )
                        .frame(width: 44, height: 44)

                    if let kind = game.collectGemKind {
                        Image(kind.tokenAssetName(theme: BoardThemeContext.current))
                            .renderingMode(.original)
                            .resizable()
                            .scaledToFit()
                            .frame(width: 28, height: 28)
                    } else {
                        Image(systemName: "flag.checkered")
                            .font(.system(size: 17, weight: .bold))
                            .foregroundStyle(.white)
                    }
                }

                VStack(alignment: .leading, spacing: 3) {
                    Text(L10n.tr("game.objective_label"))
                        .font(.system(size: 11, weight: .heavy, design: .rounded))
                        .foregroundStyle(.orange)
                        .tracking(0.6)
                        .lineLimit(1)
                        .minimumScaleFactor(0.8)

                    Text(game.level.goal.detail)
                        .font(.system(size: 17, weight: .black, design: .rounded))
                        .foregroundStyle(.white)
                        .lineLimit(3)
                        .minimumScaleFactor(0.8)
                        .fixedSize(horizontal: false, vertical: true)
                }

                Spacer(minLength: 8)

                Text(game.objectiveValueText)
                    .font(.system(size: 20, weight: .black, design: .rounded))
                    .foregroundStyle(.white)
                    .monospacedDigit()
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)
                    .layoutPriority(1)
                    .contentTransition(.numericText())
            }

            GeometryReader { geo in
                ZStack(alignment: .leading) {
                    Capsule()
                        .fill(.white.opacity(0.12))
                    Capsule()
                        .fill(
                            LinearGradient(
                                colors: objectiveAccentColors,
                                startPoint: .leading,
                                endPoint: .trailing
                            )
                        )
                        .frame(width: max(10, geo.size.width * game.progress))
                        .animation(.easeOut(duration: 0.35), value: game.progress)
                }
            }
            .frame(height: 8)

            HStack(spacing: 10) {
                StatusMetric(
                    title: L10n.tr("game.moves"),
                    value: "\(game.movesLeft)",
                    systemImage: "arrow.triangle.2.circlepath"
                )

                if !game.isScoreGoal {
                    StatusMetric(
                        title: L10n.tr("game.score"),
                        value: "\(game.score)",
                        systemImage: "star.circle.fill"
                    )
                }
            }
        }
        .padding(compact ? 10 : 14)
        .background(
            RoundedRectangle(cornerRadius: 22, style: .continuous)
                .fill(.white.opacity(0.08))
                .overlay {
                    RoundedRectangle(cornerRadius: 22, style: .continuous)
                        .stroke(
                            LinearGradient(
                                colors: [.white.opacity(0.18), .white.opacity(0.05)],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            ),
                            lineWidth: 1
                        )
                }
        )
    }

    private var comboBannerSlot: some View {
        ZStack {
            if let message = game.lastMessage {
                comboBanner(message)
                    .transition(.opacity)
            }
        }
        .frame(height: 34)
        .frame(maxWidth: .infinity)
        .animation(.easeInOut(duration: 0.18), value: game.lastMessage)
        .allowsHitTesting(false)
    }

    private func comboBanner(_ message: String) -> some View {
        HStack(spacing: 8) {
            Image(systemName: "sparkles")
                .font(.system(size: 12, weight: .bold))
                .foregroundStyle(.orange)
            Text(message)
                .font(.system(size: 13, weight: .bold, design: .rounded))
                .foregroundStyle(.white)
                .lineLimit(1)
                .minimumScaleFactor(0.8)
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 7)
        .background(.black.opacity(0.62), in: Capsule())
        .shadow(color: .black.opacity(0.35), radius: 6, y: 2)
    }

    private var objectiveAccentColors: [Color] {
        if let kind = game.collectGemKind {
            return [kind.swatchColor, kind.swatchColor.opacity(0.65)]
        }
        return [.pink, .orange]
    }

    private func boosterBar(compact: Bool = false) -> some View {
        HStack(spacing: compact ? 6 : 10) {
            ForEach(BoosterKind.allCases) { kind in
                Button {
                    useBooster(kind)
                } label: {
                    VStack(spacing: 4) {
                        ZStack(alignment: .topTrailing) {
                            Image(kind.artworkName)
                                .renderingMode(.original)
                                .resizable()
                                .scaledToFit()
                                .frame(width: 44, height: 44)
                                .background(.white.opacity(0.12), in: RoundedRectangle(cornerRadius: 14, style: .continuous))

                            Text("\(progress.boosterCount(kind))")
                                .font(.system(size: 11, weight: .black, design: .rounded))
                                .foregroundStyle(.white)
                                .padding(.horizontal, 5)
                                .padding(.vertical, 2)
                                .background(
                                    progress.boosterCount(kind) > 0 ? Color.orange : Color.gray,
                                    in: Capsule()
                                )
                                .offset(x: 8, y: -6)
                        }
                        Text(kind.title)
                            .font(.system(size: 10, weight: .bold, design: .rounded))
                            .foregroundStyle(.white.opacity(0.7))
                            .lineLimit(1)
                            .minimumScaleFactor(0.8)
                    }
                    .frame(maxWidth: .infinity)
                }
                .buttonStyle(.plain)
                .disabled(game.isBusy || game.isWon || game.awaitsBoardEntrance || progress.boosterCount(kind) == 0)
                .opacity(progress.boosterCount(kind) == 0 || game.isWon || game.awaitsBoardEntrance ? 0.4 : 1)
            }
        }
        .padding(compact ? 8 : 12)
        .background(.white.opacity(0.06), in: RoundedRectangle(cornerRadius: 18, style: .continuous))
    }

    private var colorPickerOverlay: some View {
        ZStack {
            Color.black.opacity(0.5)
                .ignoresSafeArea()
                .onTapGesture {
                    withAnimation(.easeOut(duration: 0.2)) {
                        showColorPicker = false
                    }
                }

            DuoOverlayHost(maxWidth: 380) {
            VStack(spacing: 16) {
                Text(L10n.tr("game.pick_color"))
                    .font(.system(size: 22, weight: .black, design: .rounded))
                    .foregroundStyle(.white)

                Text(L10n.tr("game.pick_color_hint"))
                    .font(.system(size: 13, weight: .medium, design: .rounded))
                    .foregroundStyle(.white.opacity(0.7))

                LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 12), count: 3), spacing: 12) {
                    ForEach(GemKind.allCases) { kind in
                        Button {
                            confirmColorBlast(kind)
                        } label: {
                            VStack(spacing: 8) {
                                ZStack {
                                    Circle()
                                        .fill(kind.swatchColor)
                                        .frame(width: 44, height: 44)
                                        .overlay(Circle().stroke(.white.opacity(0.4), lineWidth: 2))
                                    Image(kind.tokenAssetName(theme: BoardThemeContext.current))
                                        .renderingMode(.original)
                                        .resizable()
                                        .scaledToFit()
                                        .frame(width: 30, height: 30)
                                }
                                Text(kind.displayName)
                                    .font(.system(size: 12, weight: .bold, design: .rounded))
                                    .foregroundStyle(.white)
                            }
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 12)
                            .background(.white.opacity(0.08), in: RoundedRectangle(cornerRadius: 16, style: .continuous))
                        }
                        .buttonStyle(.plain)
                    }
                }

                Button(L10n.tr("game.cancel")) {
                    withAnimation(.easeOut(duration: 0.2)) {
                        showColorPicker = false
                    }
                }
                .font(.system(size: 15, weight: .semibold, design: .rounded))
                .foregroundStyle(.white.opacity(0.7))
            }
            .padding(22)
            .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 28, style: .continuous))
            }
        }
    }

    private var endOverlay: some View {
        ZStack {
            Color.black.opacity(0.45)
                .ignoresSafeArea()

            DuoOverlayHost(maxWidth: 380) {
            VStack(spacing: 16) {
                if game.isWon {
                    VictoryStarsView(
                        earned: game.earnedStars,
                        playCeremony: !victoryCeremonyCompleted,
                        showsTitle: showVictoryActions
                    ) {
                        victoryStarsFinished = true
                        presentVictoryChromeIfReady()
                    }

                    Text(starCaption)
                        .font(.system(size: 14, weight: .semibold, design: .rounded))
                        .foregroundStyle(.white.opacity(0.75))
                        .opacity(showVictoryActions ? 1 : 0)
                        .scaleEffect(
                            MotionPolicy.victoryChromeScale(
                                visible: showVictoryActions,
                                reduceMotion: reduceMotion
                            )
                        )

                    Text(overlaySubtitle)
                        .font(.system(size: 15, weight: .medium, design: .rounded))
                        .foregroundStyle(.white.opacity(0.8))
                        .multilineTextAlignment(.center)
                        .monospacedDigit()
                        .opacity(victoryOverlayVisible ? 1 : 0)

                    if showVictoryActions {
                        victoryActions
                            .transition(.opacity)
                            .disabled(isShowingInterstitial)
                            .opacity(isShowingInterstitial ? 0.55 : 1)
                            .scaleEffect(
                                MotionPolicy.victoryChromeScale(
                                    visible: showVictoryActions,
                                    reduceMotion: reduceMotion
                                )
                            )
                    }
                } else {
                    Text(L10n.tr("game.out_of_moves"))
                        .font(.system(size: 30, weight: .black, design: .rounded))
                        .foregroundStyle(.white)

                    Text(L10n.tr("ads.extra_moves.body"))
                        .font(.system(size: 15, weight: .medium, design: .rounded))
                        .foregroundStyle(.white.opacity(0.85))
                        .multilineTextAlignment(.center)

                    HStack(spacing: 6) {
                        Image(systemName: "heart.fill")
                            .foregroundStyle(.pink)
                        Text(L10n.trf("game.life_at_risk", progress.lives, LevelProgressStore.maxLives))
                            .font(.system(size: 13, weight: .bold, design: .rounded))
                            .foregroundStyle(.white.opacity(0.75))
                    }

                    if let remaining = game.remainingObjectiveText {
                        Text(remaining)
                            .font(.system(size: 16, weight: .bold, design: .rounded))
                            .foregroundStyle(.white)
                            .multilineTextAlignment(.center)
                            .monospacedDigit()
                    }

                    Text(overlaySubtitle)
                        .font(.system(size: 15, weight: .medium, design: .rounded))
                        .foregroundStyle(.white.opacity(0.8))
                        .multilineTextAlignment(.center)

                    if lossActionsVisible {
                        lossButtons
                            .transition(.opacity)
                    }
                }
            }
            .padding(24)
            .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 28, style: .continuous))
            }
        }
        .transition(reduceMotion ? .opacity : .opacity.combined(with: .scale(scale: 0.96)))
        .overlay {
            if game.isWon, !victoryCeremonyCompleted {
                Color.clear
                    .contentShape(Rectangle())
                    .onTapGesture(perform: skipVictorySequence)
            }
            if game.isLost, !lossSequenceCompleted {
                Color.clear
                    .contentShape(Rectangle())
                    .onTapGesture(perform: skipLossSequence)
            }
        }
    }

    @ViewBuilder
    private var lossButtons: some View {
        Button {
            watchAdForExtraMoves()
        } label: {
            HStack(spacing: 8) {
                if isShowingRewardedAd {
                    ProgressView()
                        .tint(.white)
                } else {
                    Image(systemName: "play.rectangle.fill")
                }
                Text(L10n.tr("ads.extra_moves.watch"))
                    .font(.system(size: 16, weight: .bold, design: .rounded))
            }
            .foregroundStyle(.white)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 14)
            .background(
                LinearGradient(colors: [.indigo, .cyan], startPoint: .leading, endPoint: .trailing),
                in: RoundedRectangle(cornerRadius: 16, style: .continuous)
            )
        }
        .buttonStyle(PressedButtonStyle())
        .disabled(isShowingRewardedAd || usedRewardedContinue)
        .opacity(usedRewardedContinue ? 0.45 : 1)

        lossActions
    }

    @ViewBuilder
    private var victoryActions: some View {
        if let next = LevelCatalog.level(id: game.level.id + 1, adventureID: game.level.adventureId),
           next.chapterId == game.level.chapterId {
            Button {
                continueAfterVictory { startNextLevel(next) }
            } label: {
                Text(L10n.trf("game.next_level", next.indexInChapter))
                    .font(.system(size: 17, weight: .bold, design: .rounded))
                    .foregroundStyle(.white)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 14)
                    .background(
                        LinearGradient(colors: [.pink, .orange], startPoint: .leading, endPoint: .trailing),
                        in: RoundedRectangle(cornerRadius: 16, style: .continuous)
                    )
            }
            .buttonStyle(PressedButtonStyle())
        }

        Button {
            continueAfterVictory { restartLevel() }
        } label: {
            Text(game.earnedStars < 3 ? L10n.tr("game.replay_stars") : L10n.tr("game.replay"))
                .font(.system(size: 16, weight: .bold, design: .rounded))
                .foregroundStyle(.white)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 13)
                .background(.white.opacity(0.14), in: RoundedRectangle(cornerRadius: 16, style: .continuous))
        }
        .buttonStyle(PressedButtonStyle())

        Button {
            continueAfterVictory {
                progress.clearActiveAttempt()
                onBack()
            }
        } label: {
            Text(mapBackTitle)
                .font(.system(size: 15, weight: .semibold, design: .rounded))
                .foregroundStyle(.white.opacity(0.7))
        }
        .buttonStyle(PressedButtonStyle())
        .padding(.top, 2)
    }

    @ViewBuilder
    private var lossActions: some View {
        if progress.boosterCount(.extraMoves) > 0 {
            Button {
                useBooster(.extraMoves)
            } label: {
                Text(L10n.trf("game.use_extra_moves", progress.boosterCount(.extraMoves)))
                    .font(.system(size: 16, weight: .bold, design: .rounded))
                    .foregroundStyle(.white)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 14)
                    .background(
                        LinearGradient(colors: [.pink, .orange], startPoint: .leading, endPoint: .trailing),
                        in: RoundedRectangle(cornerRadius: 16, style: .continuous)
                    )
            }
            .buttonStyle(PressedButtonStyle())
        }

        if !progress.canPlay {
            Text(noLivesMessage)
                .font(.system(size: 13, weight: .semibold, design: .rounded))
                .foregroundStyle(.pink.opacity(0.9))
                .multilineTextAlignment(.center)
        } else {
            Button {
                restartLevel()
            } label: {
                Text(L10n.tr("game.replay"))
                    .font(.system(size: 16, weight: .bold, design: .rounded))
                    .foregroundStyle(.white)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 13)
                    .background(.white.opacity(0.14), in: RoundedRectangle(cornerRadius: 16, style: .continuous))
            }
            .buttonStyle(PressedButtonStyle())
        }

        Button(action: requestQuit) {
            Text(mapBackTitle)
                .font(.system(size: 15, weight: .semibold, design: .rounded))
                .foregroundStyle(.white.opacity(0.7))
        }
        .buttonStyle(PressedButtonStyle())
        .padding(.top, 2)
    }

    private var headerLevelLabel: String {
        if game.level.adventureId == AdventureID.daily {
            return L10n.tr("daily.header")
        }
        return L10n.trf("game.header_level", game.level.chapterId, game.level.indexInChapter)
    }

    private var mapBackTitle: String {
        if game.level.adventureId == AdventureID.daily {
            return L10n.tr("daily.back")
        }
        return L10n.tr("game.chapter_map")
    }

    private var overlaySubtitle: String {
        if game.isWon {
            return L10n.trf("game.win_subtitle", game.level.goal.detail, displayedVictoryScore)
        }
        return L10n.trf("game.objective_prefix", game.objectiveValueText)
    }

    private var noLivesMessage: String {
        if let countdown = progress.nextLifeCountdownText {
            return L10n.trf("game.no_lives_countdown", countdown)
        }
        return L10n.tr("game.no_lives_wait")
    }

    private var starCaption: String {
        switch game.earnedStars {
        case 3: return L10n.tr("game.stars_3")
        case 2: return L10n.tr("game.stars_2")
        default: return L10n.tr("game.stars_1")
        }
    }

    private func consumeLifeIfNeeded() {
        guard !didConsumeLifeForCurrentLoss else { return }
        didConsumeLifeForCurrentLoss = true
        _ = progress.consumeLife()
        progress.clearActiveAttempt()
    }

    /// Leaving after the attempt started costs a life (same as failing), unless already won or already charged.
    private var shouldLoseLifeOnQuit: Bool {
        game.hasStartedAttempt && !game.isWon && !didConsumeLifeForCurrentLoss
    }

    private func requestQuit() {
        if shouldLoseLifeOnQuit {
            progress.refreshLives()
            showQuitConfirm = true
        } else {
            progress.clearActiveAttempt()
            onBack()
        }
    }

    private func confirmQuitWithLife() {
        consumeLifeIfNeeded()
        onBack()
    }

    private func requestBoardReset() {
        guard !game.isBusy, !game.isWon, !game.isLost else { return }
        progress.refreshLives()
        guard progress.canPlay else {
            onNoLives?()
            return
        }
        showRestartConfirm = true
    }

    private func confirmRestartWithLife() {
        progress.refreshLives()
        guard progress.consumeLife() else {
            onNoLives?()
            return
        }
        // Restart spends a life now; clear pending so a kill mid-restart isn't double-charged,
        // then a new attempt will re-mark when the player moves again.
        progress.clearActiveAttempt()
        withAnimation(.spring(response: 0.35, dampingFraction: 0.8)) {
            game.restart()
        }
        didConsumeLifeForCurrentLoss = false
        showVictoryActions = false
        victoryCeremonyCompleted = false
        resetVictoryPresentation()
        resetLossPresentation()
        usedRewardedContinue = false
    }

    /// Interstitial only after the player picks a post-victory destination.
    private func continueAfterVictory(_ action: @escaping () -> Void) {
        guard !isShowingInterstitial else { return }
        Task {
            isShowingInterstitial = true
            let chapter = LevelCatalog.chapter(
                containingLevelID: game.level.id,
                adventureID: game.level.adventureId
            )
            let isChapterFinale = chapter?.levels.last?.id == game.level.id
            let allowed = InterstitialPolicy.shouldShow(
                adventureID: game.level.adventureId,
                levelID: game.level.id,
                isChapterFinale: isChapterFinale,
                lastShownAt: InterstitialPolicy.lastShownAt()
            )
            if allowed {
                let shown = await AdMobAdsService.shared.showInterstitialIfAvailable()
                if shown {
                    InterstitialPolicy.markShown()
                }
            }
            isShowingInterstitial = false
            action()
        }
    }

    private func restartLevel() {
        progress.refreshLives()
        if game.isLost {
            consumeLifeIfNeeded()
            if !progress.canPlay {
                onNoLives?()
                return
            }
        }
        withAnimation(.spring(response: 0.35, dampingFraction: 0.8)) {
            game.restart()
        }
        didConsumeLifeForCurrentLoss = false
        showVictoryActions = false
        victoryCeremonyCompleted = false
        resetVictoryPresentation()
        resetLossPresentation()
        usedRewardedContinue = false
    }

    private func startNextLevel(_ next: LevelDefinition) {
        progress.refreshLives()
        guard progress.canPlay else {
            onNoLives?()
            return
        }
        BoardThemeContext.current = BoardTheme.forAdventure(next.adventureId)
        withAnimation(.spring(response: 0.35, dampingFraction: 0.8)) {
            game.startLevel(next)
        }
        didConsumeLifeForCurrentLoss = false
        showVictoryActions = false
        victoryCeremonyCompleted = false
        resetVictoryPresentation()
        resetLossPresentation()
        usedRewardedContinue = false
    }

    private func watchAdForExtraMoves() {
        guard !isShowingRewardedAd, !usedRewardedContinue, game.isLost else { return }
        isShowingRewardedAd = true
        Task {
            defer { isShowingRewardedAd = false }
            do {
                let rewarded = try await AdMobAdsService.shared.showRewardedAd()
                guard rewarded else {
                    showBoosterToast(L10n.tr("ads.extra_moves.unavailable"))
                    return
                }
                guard game.applyExtraMoves(count: AdMobConfig.extraMovesReward) else { return }
                usedRewardedContinue = true
                showBoosterToast(L10n.tr("ads.extra_moves.granted"))
            } catch {
                showBoosterToast(L10n.tr("ads.extra_moves.unavailable"))
            }
        }
    }

    private func useBooster(_ kind: BoosterKind) {
        guard !game.isBusy, !game.isWon else { return }
        guard progress.boosterCount(kind) > 0 else {
            showBoosterToast(L10n.trf("game.booster_none", kind.title))
            return
        }

        switch kind {
        case .extraMoves:
            guard progress.consumeBooster(kind) else { return }
            _ = game.applyExtraMoves()
            showBoosterToast(L10n.tr("game.toast_extra_moves"))
        case .bombPack:
            Task {
                let ok = await game.applyBombPack()
                if ok {
                    _ = progress.consumeBooster(kind)
                    showBoosterToast(L10n.tr("game.toast_bombs_on"))
                } else {
                    showBoosterToast(L10n.tr("game.toast_bombs_fail"))
                }
            }
        case .colorBlast:
            withAnimation(.easeInOut(duration: 0.2)) {
                showColorPicker = true
            }
        }
    }

    private func confirmColorBlast(_ kind: GemKind) {
        withAnimation(.easeOut(duration: 0.2)) {
            showColorPicker = false
        }
        Task {
            let ok = await game.applyColorBlast(kind: kind)
            if ok {
                _ = progress.consumeBooster(.colorBlast)
                showBoosterToast(L10n.tr("game.toast_color_cleared"))
            } else {
                showBoosterToast(L10n.tr("game.toast_color_none"))
            }
        }
    }

    private func showBoosterToast(_ text: String) {
        withAnimation(.spring(response: 0.3, dampingFraction: 0.8)) {
            boosterToast = text
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.2) {
            withAnimation(.easeOut(duration: 0.2)) {
                if boosterToast == text { boosterToast = nil }
            }
        }
    }

    private func resetVictoryPresentation() {
        victorySequenceGeneration += 1
        victoryOverlayVisible = false
        victoryBoardGlow = false
        victoryStarsFinished = false
        displayedVictoryScore = 0
        victoryChromeHoldScheduled = false
    }

    private func startVictoryPresentation() {
        victorySequenceGeneration += 1
        let generation = victorySequenceGeneration
        victoryOverlayVisible = false
        victoryBoardGlow = true
        victoryStarsFinished = false
        displayedVictoryScore = reduceMotion ? game.score : 0
        showVictoryActions = false
        victoryCeremonyCompleted = false
        victoryChromeHoldScheduled = false

        let glow = reduceMotion
            ? MotionPolicy.victoryReduceMotionFadeMilliseconds
            : MotionPolicy.victoryBoardGlowMilliseconds
        DispatchQueue.main.asyncAfter(deadline: .now() + Double(glow) / 1_000) {
            guard generation == victorySequenceGeneration, game.isWon else { return }
            victoryBoardGlow = false
            withAnimation(MotionPolicy.victoryChromeAnimation(reduceMotion: reduceMotion)) {
                victoryOverlayVisible = true
            }
            startVictoryScoreCount(generation: generation)
        }
    }

    private func startVictoryScoreCount(generation: Int) {
        if reduceMotion {
            displayedVictoryScore = game.score
            return
        }
        let total = game.score
        let duration = MotionPolicy.victoryScoreCountMilliseconds
        let steps = 20
        for step in 0...steps {
            let elapsed = duration * step / steps
            DispatchQueue.main.asyncAfter(deadline: .now() + Double(elapsed) / 1_000) {
                guard generation == victorySequenceGeneration, !victoryCeremonyCompleted else { return }
                displayedVictoryScore = MotionPolicy.victoryDisplayedScore(
                    elapsedMilliseconds: elapsed,
                    total: total,
                    reduceMotion: false
                )
                if step == steps {
                    presentVictoryChromeIfReady()
                }
            }
        }
    }

    private func presentVictoryChromeIfReady() {
        guard game.isWon, victoryOverlayVisible, victoryStarsFinished else { return }
        guard displayedVictoryScore == game.score || reduceMotion else { return }
        guard !victoryChromeHoldScheduled else { return }
        victoryChromeHoldScheduled = true
        let generation = victorySequenceGeneration
        let hold = reduceMotion ? 0 : MotionPolicy.victoryChromeHoldMilliseconds
        DispatchQueue.main.asyncAfter(deadline: .now() + Double(hold) / 1_000) {
            guard generation == victorySequenceGeneration, game.isWon, !victoryCeremonyCompleted else { return }
            victoryCeremonyCompleted = true
            withAnimation(MotionPolicy.victoryChromeAnimation(reduceMotion: reduceMotion)) {
                showVictoryActions = true
            }
        }
    }

    private func resetLossPresentation() {
        lossSequenceGeneration += 1
        lossOverlayVisible = false
        lossBoardDimmed = false
        lossActionsVisible = false
        lossSequenceCompleted = false
    }

    private func startLossPresentation() {
        lossSequenceGeneration += 1
        let generation = lossSequenceGeneration
        lossOverlayVisible = false
        lossActionsVisible = false
        lossSequenceCompleted = false
        lossBoardDimmed = true

        let overlayDelay = reduceMotion ? 0 : MotionPolicy.defeatOverlayDelayMilliseconds
        DispatchQueue.main.asyncAfter(deadline: .now() + Double(overlayDelay) / 1_000) {
            guard generation == lossSequenceGeneration, game.isLost else { return }
            withAnimation(MotionPolicy.defeatFadeAnimation(reduceMotion: reduceMotion)) {
                lossOverlayVisible = true
            }
        }

        let buttonsDelay = reduceMotion
            ? MotionPolicy.defeatFadeMilliseconds
            : MotionPolicy.defeatButtonsDelayMilliseconds
        DispatchQueue.main.asyncAfter(deadline: .now() + Double(buttonsDelay) / 1_000) {
            guard generation == lossSequenceGeneration, game.isLost else { return }
            withAnimation(.easeInOut(duration: Double(MotionPolicy.defeatFadeMilliseconds) / 1_000)) {
                lossActionsVisible = true
                lossSequenceCompleted = true
            }
        }
    }

    private func skipLossSequence() {
        guard game.isLost, !lossSequenceCompleted else { return }
        lossSequenceGeneration += 1
        lossBoardDimmed = true
        lossOverlayVisible = true
        lossActionsVisible = true
        lossSequenceCompleted = true
    }

    private func skipVictorySequence() {
        guard game.isWon, !victoryCeremonyCompleted else { return }
        victorySequenceGeneration += 1
        victoryBoardGlow = false
        victoryOverlayVisible = true
        victoryStarsFinished = true
        displayedVictoryScore = game.score
        victoryCeremonyCompleted = true
        victoryChromeHoldScheduled = false
        showVictoryActions = true
    }

    /// Local simulator capture only. Not used in Release.
    private func applyDebugLaunchOverlay() {
        #if DEBUG
        let args = ProcessInfo.processInfo.arguments
        if args.contains("-gmColor") {
            activeObstacleTip = nil
            showColorPicker = true
        }
        if args.contains("-gmWin") {
            activeObstacleTip = nil
            game.debugForceWin()
            victoryCeremonyCompleted = true
            victoryOverlayVisible = true
            victoryStarsFinished = true
            displayedVictoryScore = game.score
            showVictoryActions = true
        }
        if args.contains("-gmLose") {
            activeObstacleTip = nil
            game.debugForceLoss()
            lossBoardDimmed = !reduceMotion
            lossOverlayVisible = true
            lossActionsVisible = true
            lossSequenceCompleted = true
        }
        #endif
    }
}

struct ATTPrePromptOverlay: View {
    let onContinue: () -> Void
    let onLater: () -> Void

    var body: some View {
        ZStack {
            Color.black.opacity(0.55)
                .ignoresSafeArea()

            DuoOverlayHost(maxWidth: 380) {
                VStack(spacing: 16) {
                    Image(systemName: "hand.raised.circle.fill")
                        .font(.system(size: 52))
                        .foregroundStyle(
                            LinearGradient(
                                colors: [.cyan, .indigo],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            )
                        )

                    Text(L10n.tr("att.preprompt.title"))
                        .font(.system(size: 24, weight: .black, design: .rounded))
                        .foregroundStyle(.white)
                        .multilineTextAlignment(.center)

                    Text(L10n.tr("att.preprompt.message"))
                        .font(.system(size: 15, weight: .medium, design: .rounded))
                        .foregroundStyle(.white.opacity(0.85))
                        .multilineTextAlignment(.center)
                        .fixedSize(horizontal: false, vertical: true)

                    Button(action: onContinue) {
                        Text(L10n.tr("att.preprompt.continue"))
                            .font(.system(size: 17, weight: .bold, design: .rounded))
                            .foregroundStyle(.white)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 14)
                            .background(
                                LinearGradient(
                                    colors: [.indigo, .cyan],
                                    startPoint: .leading,
                                    endPoint: .trailing
                                ),
                                in: RoundedRectangle(cornerRadius: 16, style: .continuous)
                            )
                    }
                    .buttonStyle(PressedButtonStyle())

                    Button(action: onLater) {
                        Text(L10n.tr("att.preprompt.later"))
                            .font(.system(size: 16, weight: .bold, design: .rounded))
                            .foregroundStyle(.white)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 13)
                            .background(.white.opacity(0.14), in: RoundedRectangle(cornerRadius: 16, style: .continuous))
                    }
                    .buttonStyle(PressedButtonStyle())
                }
                .padding(24)
                .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 28, style: .continuous))
            }
        }
        .transition(.opacity.combined(with: .scale(scale: 0.96)))
    }
}

struct AppReviewPromptOverlay: View {
    let onRate: () -> Void
    let onLater: () -> Void
    let onDecline: () -> Void

    var body: some View {
        ZStack {
            Color.black.opacity(0.55)
                .ignoresSafeArea()

            DuoOverlayHost(maxWidth: 380) {
            VStack(spacing: 16) {
                Image(systemName: "star.circle.fill")
                    .font(.system(size: 52))
                    .foregroundStyle(
                        LinearGradient(
                            colors: [.orange, .yellow],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
                    .shadow(color: .orange.opacity(0.45), radius: 10, y: 4)

                Text(L10n.tr("review.title"))
                    .font(.system(size: 24, weight: .black, design: .rounded))
                    .foregroundStyle(.white)
                    .multilineTextAlignment(.center)

                Text(L10n.tr("review.message"))
                    .font(.system(size: 15, weight: .medium, design: .rounded))
                    .foregroundStyle(.white.opacity(0.85))
                    .multilineTextAlignment(.center)
                    .fixedSize(horizontal: false, vertical: true)

                Button(action: onRate) {
                    Text(L10n.tr("review.rate"))
                        .font(.system(size: 17, weight: .bold, design: .rounded))
                        .foregroundStyle(.white)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 14)
                        .background(
                            LinearGradient(
                                colors: [.orange, .pink],
                                startPoint: .leading,
                                endPoint: .trailing
                            ),
                            in: RoundedRectangle(cornerRadius: 16, style: .continuous)
                        )
                }
                .buttonStyle(PressedButtonStyle())

                Button(action: onLater) {
                    Text(L10n.tr("review.later"))
                        .font(.system(size: 16, weight: .bold, design: .rounded))
                        .foregroundStyle(.white)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 13)
                        .background(.white.opacity(0.14), in: RoundedRectangle(cornerRadius: 16, style: .continuous))
                }
                .buttonStyle(PressedButtonStyle())

                Button(action: onDecline) {
                    Text(L10n.tr("review.decline"))
                        .font(.system(size: 14, weight: .semibold, design: .rounded))
                        .foregroundStyle(.white.opacity(0.55))
                }
                .buttonStyle(PressedButtonStyle())
                .padding(.top, 2)
            }
            .padding(24)
            .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 28, style: .continuous))
            }
        }
        .transition(.opacity.combined(with: .scale(scale: 0.96)))
    }
}

struct ObstacleTipOverlay: View {
    let tip: ObstacleTipKind
    var theme: BoardTheme = .gems
    let onDismiss: () -> Void

    private var accents: [Color] { tip.accentColors(theme: theme) }

    var body: some View {
        ZStack {
            LinearGradient(
                colors: tip.scrimColors(theme: theme),
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
            .ignoresSafeArea()
            .overlay {
                RadialGradient(
                    colors: [accents.last?.opacity(0.35) ?? .clear, .clear],
                    center: .top,
                    startRadius: 20,
                    endRadius: 320
                )
                .ignoresSafeArea()
            }

            DuoOverlayHost(maxWidth: 380) {
            VStack(spacing: 18) {
                tipHero
                    .frame(width: 112, height: 112)
                    .shadow(color: accents.first?.opacity(0.55) ?? .black.opacity(0.35), radius: 16, y: 6)

                Text(L10n.tr("obstacle.tip_title"))
                    .font(.system(size: 13, weight: .bold, design: .rounded))
                    .foregroundStyle(accents.last ?? .orange)

                Text(tip.title(theme: theme))
                    .font(.system(size: 26, weight: .black, design: .rounded))
                    .foregroundStyle(.white)

                Text(tip.message(theme: theme))
                    .font(.system(size: 15, weight: .medium, design: .rounded))
                    .foregroundStyle(.white.opacity(0.85))
                    .multilineTextAlignment(.center)
                    .fixedSize(horizontal: false, vertical: true)

                Button(action: onDismiss) {
                    Text(L10n.tr("obstacle.got_it"))
                        .font(.system(size: 17, weight: .bold, design: .rounded))
                        .foregroundStyle(.white)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 14)
                        .background(
                            LinearGradient(
                                colors: accents,
                                startPoint: .leading,
                                endPoint: .trailing
                            ),
                            in: RoundedRectangle(cornerRadius: 16, style: .continuous)
                        )
                }
                .buttonStyle(PressedButtonStyle())
            }
            .padding(24)
            .background {
                RoundedRectangle(cornerRadius: 28, style: .continuous)
                    .fill(
                        LinearGradient(
                            colors: [
                                Color.white.opacity(0.14),
                                Color.black.opacity(0.28)
                            ],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
                    .overlay {
                        RoundedRectangle(cornerRadius: 28, style: .continuous)
                            .stroke(
                                LinearGradient(
                                    colors: [
                                        accents.last?.opacity(0.75) ?? .white.opacity(0.4),
                                        accents.first?.opacity(0.25) ?? .white.opacity(0.1)
                                    ],
                                    startPoint: .topLeading,
                                    endPoint: .bottomTrailing
                                ),
                                lineWidth: 1.5
                            )
                    }
                    .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 28, style: .continuous))
            }
            }
        }
        .transition(.opacity.combined(with: .scale(scale: 0.96)))
    }

    @ViewBuilder
    private var tipHero: some View {
        let asset = tip.tipAssetName(theme: theme)
        ZStack {
            Circle()
                .fill(
                    RadialGradient(
                        colors: [
                            accents.last?.opacity(0.45) ?? .white.opacity(0.25),
                            accents.first?.opacity(0.18) ?? .white.opacity(0.08),
                            Color.clear
                        ],
                        center: .center,
                        startRadius: 4,
                        endRadius: 58
                    )
                )

            Image(asset)
                .renderingMode(.original)
                .resizable()
                .scaledToFit()
                .padding(theme == .gems ? 8 : 14)
        }
    }
}

struct StatChip: View {
    let title: String
    let value: String

    var body: some View {
        VStack(spacing: 2) {
            Text(title.uppercased())
                .font(.system(size: 10, weight: .bold, design: .rounded))
                .foregroundStyle(.white.opacity(0.5))
            Text(value)
                .font(.system(size: 18, weight: .heavy, design: .rounded))
                .foregroundStyle(.white)
                .contentTransition(.numericText())
                .minimumScaleFactor(0.7)
                .lineLimit(1)
        }
    }
}

private struct StatusMetric: View {
    let title: String
    let value: String
    let systemImage: String

    var body: some View {
        HStack(spacing: 10) {
            Image(systemName: systemImage)
                .font(.system(size: 14, weight: .bold))
                .foregroundStyle(.white.opacity(0.55))
                .frame(width: 28, height: 28)
                .background(.white.opacity(0.08), in: Circle())

            VStack(alignment: .leading, spacing: 1) {
                Text(title.uppercased())
                    .font(.system(size: 10, weight: .bold, design: .rounded))
                    .foregroundStyle(.white.opacity(0.45))
                Text(value)
                    .font(.system(size: 18, weight: .black, design: .rounded))
                    .foregroundStyle(.white)
                    .monospacedDigit()
                    .contentTransition(.numericText())
            }
            Spacer(minLength: 0)
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 10)
        .frame(maxWidth: .infinity)
        .background(.white.opacity(0.06), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
    }
}
