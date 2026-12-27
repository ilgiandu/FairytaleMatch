import SwiftUI

struct DailyStampCardView: View {
    @Bindable var progress: LevelProgressStore
    /// Non-nil when opened right after unlocking today's streak gem.
    let celebration: DailyStampEvent?
    let onDone: () -> Void

    @State private var revealedCount: Int
    @State private var showRewardPopup = false
    @State private var showComeBackPopup = false
    @State private var didRunCelebration = false

    init(progress: LevelProgressStore, celebration: DailyStampEvent?, onDone: @escaping () -> Void) {
        self.progress = progress
        self.celebration = celebration
        self.onDone = onDone
        let current = progress.displayedDailyStampCount
        if let celebration {
            _revealedCount = State(initialValue: max(0, celebration.stampCount - 1))
        } else {
            _revealedCount = State(initialValue: current)
        }
    }

    var body: some View {
        GeometryReader { geo in
            let canvas = DuoCanvas.resolve(in: geo)
            let metrics = DailyLayout.metrics(for: canvas.size)
            ZStack {
                Group {
                    if let fold = canvas.fold {
                        foldBody(fold: fold, metrics: metrics)
                    } else {
                        poseBody(metrics: metrics)
                    }
                }

                if showRewardPopup {
                    DailyCelebrationPopup(
                        title: rewardAlertTitle,
                        message: rewardAlertMessage,
                        artwork: rewardArtwork,
                        buttonTitle: L10n.tr("daily.stamp.continue"),
                        metrics: metrics
                    ) {
                        showRewardPopup = false
                        showComeBackPopup = true
                    }
                } else if showComeBackPopup {
                    DailyCelebrationPopup(
                        title: L10n.tr("daily.stamp.tomorrow_title"),
                        message: L10n.tr("daily.stamp.tomorrow_body"),
                        artwork: .sealCheck,
                        buttonTitle: L10n.tr("daily.stamp.ok"),
                        metrics: metrics,
                        onPrimary: onDone
                    )
                }
            }
            .frame(width: geo.size.width, height: geo.size.height)
        }
        .onAppear {
            progress.refreshDailyStampStreak()
            guard !didRunCelebration, let celebration else { return }
            didRunCelebration = true
            runCelebration(celebration)
        }
    }

    @ViewBuilder
    private func poseBody(metrics: DailyPoseMetrics) -> some View {
        switch metrics.family {
        case .compactPortrait, .compactLandscape:
            stackedBody(metrics: metrics)
        case .largePortrait:
            largePortraitBody(metrics: metrics)
        case .largeLandscape:
            largeLandscapeBody(metrics: metrics)
        }
    }

    private func stackedBody(metrics: DailyPoseMetrics) -> some View {
        VStack(spacing: 0) {
            header(metrics: metrics)
            ScrollView(showsIndicators: false) {
                VStack(spacing: metrics.stackSpacing + 4) {
                    progressLabel
                    gemGrid(metrics: metrics)
                    milestonesCard(metrics: metrics)
                }
                .padding(.horizontal, metrics.contentPadding)
                .padding(.bottom, metrics.scrollBottomInset + 8)
            }
        }
    }

    private func largePortraitBody(metrics: DailyPoseMetrics) -> some View {
        VStack(spacing: 0) {
            header(metrics: metrics)
            GeometryReader { inner in
                ScrollView(showsIndicators: false) {
                    VStack(spacing: 22) {
                        progressLabel
                        gemGrid(metrics: metrics)
                        Spacer(minLength: 18)
                        milestonesCard(metrics: metrics)
                    }
                    .frame(maxWidth: metrics.columnMaxWidth)
                    .frame(maxWidth: .infinity)
                    .frame(minHeight: inner.size.height, alignment: .top)
                    .padding(.horizontal, metrics.contentPadding)
                    .padding(.bottom, 20)
                }
            }
        }
    }

    private func largeLandscapeBody(metrics: DailyPoseMetrics) -> some View {
        VStack(spacing: 0) {
            header(metrics: metrics)
            HStack(alignment: .top, spacing: DailyLayout.largeLandscapeColumnGap) {
                ScrollView(showsIndicators: false) {
                    VStack(spacing: 14) {
                        progressLabel
                        gemGrid(metrics: metrics)
                    }
                    .padding(.bottom, metrics.scrollBottomInset)
                }
                .frame(maxWidth: .infinity, alignment: .top)

                ScrollView(showsIndicators: false) {
                    milestonesCard(metrics: metrics)
                        .padding(.bottom, metrics.scrollBottomInset)
                }
                .frame(maxWidth: .infinity, alignment: .top)
            }
            .padding(.horizontal, metrics.contentPadding)
            .padding(.bottom, 16)
        }
    }

    private func foldBody(fold: DuoFoldPanes, metrics: DailyPoseMetrics) -> some View {
        DuoPaneSplit(fold: fold) {
            VStack(spacing: 0) {
                header(metrics: metrics)
                ScrollView(showsIndicators: false) {
                    VStack(spacing: 12) {
                        progressLabel
                        gemGrid(metrics: metrics)
                    }
                    .padding(.horizontal, 16)
                    .padding(.bottom, metrics.scrollBottomInset)
                }
            }
        } second: {
            ScrollView(showsIndicators: false) {
                milestonesCard(metrics: metrics)
                    .padding(.horizontal, 16)
                    .padding(.top, fold.axis == .vertical ? 18 : 8)
                    .padding(.bottom, metrics.scrollBottomInset + 8)
            }
        }
    }

    private func header(metrics: DailyPoseMetrics) -> some View {
        HStack(alignment: .center, spacing: 12) {
            if celebration == nil {
                DailyBackButton(action: onDone, accessibilityLabel: L10n.tr("a11y.back_menu"))
            } else {
                Color.clear.frame(width: DailyLayout.touchTarget, height: DailyLayout.touchTarget)
            }

            VStack(alignment: .leading, spacing: metrics.compactChrome ? 2 : 4) {
                Text(L10n.tr("daily.stamp.title"))
                    .font(.system(size: metrics.headerTitleSize, weight: .black, design: .serif))
                    .foregroundStyle(.white)
                    .fixedSize(horizontal: false, vertical: true)
                Text(L10n.tr("daily.stamp.subtitle"))
                    .font(.system(size: metrics.compactChrome ? 13 : 14, weight: .medium, design: .serif))
                    .foregroundStyle(.white.opacity(0.7))
                    .fixedSize(horizontal: false, vertical: true)
            }

            Spacer(minLength: 0)
        }
        .padding(.horizontal, metrics.contentPadding)
        .padding(.top, metrics.compactChrome ? 4 : 8)
        .padding(.bottom, metrics.compactChrome ? 8 : 12)
    }

    private var progressLabel: some View {
        Text(L10n.trf("daily.stamp.progress", filledCount, LevelProgressStore.dailyStampSlots))
            .font(.system(size: 15, weight: .bold, design: .serif))
            .monospacedDigit()
            .foregroundStyle(Color(red: 1.0, green: 0.78, blue: 0.35))
            .frame(maxWidth: .infinity)
            .padding(.top, 4)
    }

    /// Revealed gems for UI (Debug unlock-all shows the full collection).
    private var filledCount: Int {
        #if DEBUG
        if celebration == nil, progress.debugUnlockAllContent {
            return LevelProgressStore.dailyStampSlots
        }
        #endif
        return revealedCount
    }

    private func gemGrid(metrics: DailyPoseMetrics) -> some View {
        let spacing = DailyLayout.collectionSpacing(family: metrics.family)
        let columns = Array(
            repeating: GridItem(.flexible(), spacing: spacing),
            count: metrics.collectionColumns
        )
        return StorybookPanel(compact: metrics.compactChrome, contentInsets: metrics.panelInsets) {
            LazyVGrid(columns: columns, spacing: spacing + 6) {
                ForEach(DailyStreakGem.allCases) { gem in
                    gemCell(gem, metrics: metrics)
                }
            }
            .padding(.top, 2)
            .padding(.bottom, 2)
        }
    }

    private func gemCell(_ gem: DailyStreakGem, metrics: DailyPoseMetrics) -> some View {
        let filled = gem.rawValue <= filledCount
        let isMilestone = LevelProgressStore.dailyStampMilestones[gem.rawValue] != nil
        let isNewest = celebration != nil && gem.rawValue == celebration?.stampCount && filled
        let side = metrics.collectionCellSide
        let bookmarkSize = metrics.prizeBookmark

        return VStack(spacing: 6) {
            ZStack(alignment: .topTrailing) {
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .fill(Color(red: 0.08, green: 0.11, blue: 0.24).opacity(filled ? 1 : 0.72))
                    .overlay {
                        RoundedRectangle(cornerRadius: 12, style: .continuous)
                            .strokeBorder(
                                Color(red: 0.86, green: 0.70, blue: 0.32).opacity(filled ? 0.95 : 0.45),
                                lineWidth: filled ? 1.8 : 1.2
                            )
                    }

                Image(gem.assetName)
                    .resizable()
                    .scaledToFit()
                    .padding(side * 0.12)
                    .opacity(filled ? 1 : 0.22)
                    .saturation(filled ? 1 : 0.15)
                    .scaleEffect(isNewest ? 1.06 : 1)
                    .frame(width: side, height: side)

                if isMilestone {
                    StorybookIcon(
                        name: filled ? StorybookIconAsset.sealCheck : StorybookIconAsset.stars,
                        size: filled ? metrics.prizeSeal : bookmarkSize
                    )
                    .offset(x: 5, y: -5)
                }
            }
            .frame(width: side, height: side)
            .frame(maxWidth: .infinity)

            Text(L10n.trf("daily.stamp.day_label", gem.rawValue))
                .font(.system(size: metrics.compactChrome ? 10 : 12, weight: .bold, design: .serif))
                .monospacedDigit()
                .foregroundStyle(filled ? .white.opacity(0.9) : .white.opacity(0.4))
                .fixedSize(horizontal: false, vertical: true)
        }
        .accessibilityLabel(
            filled
                ? L10n.trf("daily.stamp.day_label", gem.rawValue)
                : L10n.trf("daily.stamp.locked_gem", L10n.trf("daily.stamp.day_label", gem.rawValue))
        )
    }

    private func milestonesCard(metrics: DailyPoseMetrics) -> some View {
        StorybookPanel(compact: metrics.compactChrome, contentInsets: metrics.panelInsets) {
            VStack(alignment: .leading, spacing: 12) {
                Text(L10n.tr("daily.stamp.rewards_title"))
                    .font(.system(size: 13, weight: .bold, design: .serif))
                    .foregroundStyle(.white.opacity(0.55))
                    .fixedSize(horizontal: false, vertical: true)

                milestoneRow(slot: 3, text: L10n.tr("daily.stamp.reward_3"), metrics: metrics)
                milestoneRow(slot: 5, text: L10n.tr("daily.stamp.reward_5"), metrics: metrics)
                milestoneRow(slot: 7, text: L10n.tr("daily.stamp.reward_7"), metrics: metrics)
                milestoneRow(slot: 10, text: L10n.tr("daily.stamp.reward_10"), metrics: metrics)

                Text(L10n.tr("daily.stamp.reset_hint"))
                    .font(.system(size: 12, weight: .medium, design: .serif))
                    .foregroundStyle(.white.opacity(0.45))
                    .fixedSize(horizontal: false, vertical: true)
                    .padding(.top, 2)
            }
        }
    }

    private func milestoneRow(slot: Int, text: String, metrics: DailyPoseMetrics) -> some View {
        let reached = filledCount >= slot
        let gem = DailyStreakGem.at(slot: slot)
        return HStack(alignment: .top, spacing: 10) {
            if let gem {
                Image(gem.assetName)
                    .resizable()
                    .scaledToFit()
                    .frame(width: 32, height: 32)
                    .opacity(reached ? 1 : 0.35)
            }
            Text(L10n.trf("daily.stamp.day_label", slot))
                .font(.system(size: 13, weight: .bold, design: .serif))
                .monospacedDigit()
                .foregroundStyle(.white.opacity(0.55))
                .frame(minWidth: 72, alignment: .leading)
                .fixedSize(horizontal: false, vertical: true)
            Text(text)
                .font(.system(size: 14, weight: .semibold, design: .serif))
                .foregroundStyle(reached ? .white : .white.opacity(0.55))
                .fixedSize(horizontal: false, vertical: true)
            Spacer(minLength: 0)
            if reached {
                StorybookIcon(name: StorybookIconAsset.sealCheck, size: metrics.prizeSeal)
            }
        }
    }

    private var rewardArtwork: DailyCelebrationArtwork {
        if let slot = celebration?.stampCount, let gem = DailyStreakGem.at(slot: slot) {
            return .unlockedGem(gem)
        }
        return .sealCheck
    }

    private var rewardAlertTitle: String {
        guard let reward = celebration?.reward else { return "" }
        switch reward {
        case .crystalWeek:
            return L10n.tr("daily.stamp.perfect_title")
        case .bomb, .colorBlast, .extraMoves:
            return L10n.tr("daily.stamp.reward_title")
        }
    }

    private var rewardAlertMessage: String {
        guard let celebration, let reward = celebration.reward else { return "" }
        let dayLabel = L10n.trf("daily.stamp.day_label", celebration.stampCount)
        switch reward {
        case .crystalWeek:
            return L10n.trf("daily.stamp.perfect_body", reward.boosterSummary)
        case .bomb, .colorBlast, .extraMoves:
            return L10n.trf("daily.stamp.reward_body", dayLabel, reward.boosterSummary)
        }
    }

    private func runCelebration(_ event: DailyStampEvent) {
        withAnimation(.spring(response: 0.45, dampingFraction: 0.65)) {
            revealedCount = event.stampCount
        }
        GameFeedback.win()

        DispatchQueue.main.asyncAfter(deadline: .now() + 0.55) {
            if event.reward != nil {
                showRewardPopup = true
            } else {
                showComeBackPopup = true
            }
        }
    }
}

enum DailyCelebrationArtwork: Equatable {
    case sealCheck
    case unlockedGem(DailyStreakGem)
}

/// Proprietary Daily completion card: night-blue storybook panel, gold frame, existing copy.
struct DailyCelebrationPopup: View {
    let title: String
    let message: String
    let artwork: DailyCelebrationArtwork
    let buttonTitle: String
    let metrics: DailyPoseMetrics
    let onPrimary: () -> Void

    var body: some View {
        ZStack {
            Color(red: 0.04, green: 0.06, blue: 0.14).opacity(0.82)
                .ignoresSafeArea()

            DuoOverlayHost(maxWidth: metrics.popupMaxWidth) {
                StorybookPanel(compact: metrics.compactChrome, contentInsets: metrics.panelInsets) {
                    VStack(spacing: metrics.compactChrome ? 14 : 18) {
                        artworkView
                            .accessibilityHidden(true)

                        Text(title)
                            .font(.system(size: metrics.compactChrome ? 24 : 28, weight: .black, design: .serif))
                            .foregroundStyle(.white)
                            .multilineTextAlignment(.center)
                            .fixedSize(horizontal: false, vertical: true)

                        Text(message)
                            .font(.system(size: metrics.compactChrome ? 15 : 16, weight: .medium, design: .serif))
                            .foregroundStyle(.white.opacity(0.85))
                            .multilineTextAlignment(.center)
                            .fixedSize(horizontal: false, vertical: true)

                        StorybookPrimaryButton(buttonTitle, action: onPrimary)
                    }
                    .frame(maxWidth: .infinity)
                }
            }
        }
        .transition(.opacity.combined(with: .scale(scale: 0.96)))
        .accessibilityAddTraits(.isModal)
    }

    @ViewBuilder
    private var artworkView: some View {
        switch artwork {
        case .sealCheck:
            StorybookIcon(name: StorybookIconAsset.sealCheck, size: metrics.popupHero)
        case .unlockedGem(let gem):
            Image(gem.assetName)
                .renderingMode(.original)
                .resizable()
                .interpolation(.high)
                .scaledToFit()
                .frame(width: metrics.popupHero, height: metrics.popupHero)
        }
    }
}
