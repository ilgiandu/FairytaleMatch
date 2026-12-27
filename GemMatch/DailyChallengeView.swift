import SwiftUI

struct DailyChallengeView: View {
    @Bindable var progress: LevelProgressStore
    @Environment(AppLanguageStore.self) private var language
    let onBack: () -> Void
    let onPlay: (LevelDefinition) -> Void
    var onOpenStamps: (() -> Void)? = nil
    var onNoLives: (() -> Void)? = nil

    private var level: LevelDefinition { DailyChallenge.level() }
    private var isCleared: Bool { progress.isDailyCleared() }

    var body: some View {
        GeometryReader { geo in
            let canvas = DuoCanvas.resolve(in: geo)
            let metrics = DailyLayout.metrics(for: canvas.size)
            Group {
                if let fold = canvas.fold {
                    foldBody(fold: fold, metrics: metrics)
                } else {
                    poseBody(metrics: metrics)
                }
            }
            .frame(width: geo.size.width, height: geo.size.height)
        }
        .onAppear {
            progress.refreshDailyStampStreak()
        }
    }

    @ViewBuilder
    private func poseBody(metrics: DailyPoseMetrics) -> some View {
        switch metrics.family {
        case .compactPortrait, .compactLandscape:
            compactStack(metrics: metrics)
        case .largePortrait:
            largePortraitBody(metrics: metrics)
        case .largeLandscape:
            largeLandscapeBody(metrics: metrics)
        }
    }

    private func compactStack(metrics: DailyPoseMetrics) -> some View {
        VStack(spacing: 0) {
            header(metrics: metrics)
                .padding(.horizontal, metrics.contentPadding)
                .padding(.top, metrics.family == .compactLandscape ? 2 : 6)
                .padding(.bottom, 8)

            ScrollView(showsIndicators: false) {
                VStack(spacing: metrics.stackSpacing) {
                    heroCard(metrics: metrics)
                    stampCard(metrics: metrics)
                    detailsCard(metrics: metrics)
                }
                .padding(.horizontal, metrics.contentPadding)
                .padding(.bottom, metrics.scrollBottomInset)
            }

            playButton(metrics: metrics)
                .padding(.horizontal, metrics.contentPadding)
                .padding(.top, 6)
                .padding(.bottom, metrics.family == .compactLandscape ? 8 : 10)
        }
    }

    private func largePortraitBody(metrics: DailyPoseMetrics) -> some View {
        VStack(spacing: 0) {
            header(metrics: metrics)
                .padding(.horizontal, metrics.contentPadding)
                .padding(.top, 8)
                .padding(.bottom, 12)

            GeometryReader { inner in
                ScrollView(showsIndicators: false) {
                    VStack(spacing: metrics.stackSpacing) {
                        heroCard(metrics: metrics)
                        stampCard(metrics: metrics)
                        detailsCard(metrics: metrics)
                        Spacer(minLength: metrics.stackSpacing)
                        playButton(metrics: metrics)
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
                .padding(.horizontal, metrics.contentPadding)
                .padding(.top, 8)
                .padding(.bottom, 12)

            HStack(alignment: .top, spacing: DailyLayout.largeLandscapeColumnGap) {
                ScrollView(showsIndicators: false) {
                    VStack(spacing: metrics.stackSpacing) {
                        heroCard(metrics: metrics)
                        stampCard(metrics: metrics)
                    }
                    .padding(.bottom, metrics.scrollBottomInset)
                }
                .frame(maxWidth: .infinity, alignment: .top)

                ScrollView(showsIndicators: false) {
                    VStack(spacing: metrics.stackSpacing) {
                        detailsCard(metrics: metrics)
                        playButton(metrics: metrics)
                    }
                    .padding(.bottom, metrics.scrollBottomInset)
                }
                .frame(maxWidth: .infinity, alignment: .top)
            }
            .padding(.horizontal, metrics.contentPadding)
            .padding(.bottom, 20)
        }
    }

    private func foldBody(fold: DuoFoldPanes, metrics: DailyPoseMetrics) -> some View {
        DuoPaneSplit(fold: fold) {
            VStack(spacing: 0) {
                header(metrics: metrics)
                    .padding(.horizontal, 16)
                    .padding(.top, 6)
                    .padding(.bottom, 8)
                ScrollView(showsIndicators: false) {
                    VStack(spacing: 10) {
                        heroCard(metrics: metrics)
                        stampCard(metrics: metrics)
                    }
                    .padding(.horizontal, 16)
                    .padding(.bottom, metrics.scrollBottomInset)
                }
            }
        } second: {
            VStack(spacing: 12) {
                detailsCard(metrics: metrics)
                playButton(metrics: metrics)
                Spacer(minLength: 0)
            }
            .padding(.top, fold.axis == .vertical ? 16 : 8)
            .padding(.horizontal, 16)
            .padding(.bottom, 12)
        }
    }

    private func header(metrics: DailyPoseMetrics) -> some View {
        HStack(alignment: .center, spacing: 12) {
            DailyBackButton(action: onBack, accessibilityLabel: L10n.tr("a11y.back_menu"))

            VStack(alignment: .leading, spacing: metrics.compactChrome ? 2 : 4) {
                Text(L10n.tr("daily.title"))
                    .font(.system(size: metrics.headerTitleSize, weight: .black, design: .serif))
                    .foregroundStyle(.white)
                    .fixedSize(horizontal: false, vertical: true)
                Text(L10n.tr("daily.subtitle"))
                    .font(.system(size: metrics.compactChrome ? 13 : 14, weight: .medium, design: .serif))
                    .foregroundStyle(.white.opacity(0.7))
                    .fixedSize(horizontal: false, vertical: true)
            }

            Spacer(minLength: 8)

            LivesBadge(progress: progress, compact: true)
        }
    }

    private func heroCard(metrics: DailyPoseMetrics) -> some View {
        StorybookPanel(compact: metrics.compactChrome, contentInsets: metrics.panelInsets) {
            HStack(alignment: .top, spacing: metrics.compactChrome ? 12 : 16) {
                Image(heroGem.assetName)
                    .resizable()
                    .scaledToFit()
                    .frame(width: metrics.heroGem, height: metrics.heroGem)

                VStack(alignment: .leading, spacing: metrics.compactChrome ? 5 : 8) {
                    HStack(spacing: 8) {
                        Text(formattedDate)
                            .font(.system(size: 12, weight: .bold, design: .serif))
                            .monospacedDigit()
                            .foregroundStyle(Color(red: 1.0, green: 0.86, blue: 0.45))
                            .padding(.horizontal, 9)
                            .padding(.vertical, 4)
                            .background(.black.opacity(0.28), in: Capsule())

                        if isCleared {
                            HStack(spacing: 5) {
                                StorybookIcon(name: StorybookIconAsset.sealCheck, size: metrics.prizeSeal)
                                Text(L10n.tr("daily.completed"))
                                    .font(.system(size: 12, weight: .bold, design: .serif))
                                    .foregroundStyle(Color(red: 1.0, green: 0.86, blue: 0.45))
                            }
                            .padding(.horizontal, 8)
                            .padding(.vertical, 3)
                            .background(.black.opacity(0.28), in: Capsule())
                        }
                    }

                    Text(level.title)
                        .font(.system(size: metrics.compactChrome ? 18 : 22, weight: .heavy, design: .serif))
                        .foregroundStyle(.white)
                        .fixedSize(horizontal: false, vertical: true)

                    Text(level.hint)
                        .font(.system(size: metrics.compactChrome ? 12 : 14, weight: .semibold, design: .serif))
                        .foregroundStyle(.white.opacity(0.82))
                        .fixedSize(horizontal: false, vertical: true)

                    if isCleared {
                        HStack(spacing: 6) {
                            Text(L10n.tr("daily.best_stars"))
                                .font(.system(size: 12, weight: .bold, design: .serif))
                                .foregroundStyle(.white.opacity(0.7))
                            DailyStarsRow(filled: progress.dailyStars(), size: metrics.compactChrome ? 16 : 20)
                        }
                    }
                }

                Spacer(minLength: 0)
            }
        }
    }

    private func stampCard(metrics: DailyPoseMetrics) -> some View {
        let previewGem = DailyStreakGem.at(slot: max(1, min(progress.displayedDailyStampCount, LevelProgressStore.dailyStampSlots)))
            ?? .ruby
        return Button {
            onOpenStamps?()
        } label: {
            StorybookPanel(compact: metrics.compactChrome, contentInsets: metrics.panelInsets) {
                VStack(alignment: .leading, spacing: metrics.compactChrome ? 10 : 14) {
                    HStack(spacing: metrics.compactChrome ? 12 : 16) {
                        stampPreview(gem: previewGem, metrics: metrics)

                        VStack(alignment: .leading, spacing: metrics.compactChrome ? 4 : 6) {
                            Text(L10n.tr("daily.stamp.title"))
                                .font(.system(size: metrics.compactChrome ? 16 : 18, weight: .heavy, design: .serif))
                                .foregroundStyle(.white)
                                .fixedSize(horizontal: false, vertical: true)

                            Text(L10n.trf("daily.stamp.progress", progress.displayedDailyStampCount, LevelProgressStore.dailyStampSlots))
                                .font(.system(size: 13, weight: .semibold, design: .serif))
                                .foregroundStyle(.white.opacity(0.78))
                                .monospacedDigit()
                        }

                        Spacer(minLength: 0)

                        DailyChevronIcon(size: 28, mirrored: true)
                    }

                    collectionPreview(metrics: metrics)
                        .padding(.top, 4)
                        .padding(.bottom, 6)
                }
            }
        }
        .buttonStyle(PressedButtonStyle())
    }

    private func detailsCard(metrics: DailyPoseMetrics) -> some View {
        StorybookPanel(compact: metrics.compactChrome, contentInsets: metrics.panelInsets) {
            VStack(alignment: .leading, spacing: metrics.compactChrome ? 12 : 16) {
                detailRow(
                    icon: StorybookIconAsset.dailyFlag,
                    title: L10n.tr("daily.objective"),
                    value: level.goal.detail,
                    metrics: metrics
                )
                detailRow(
                    icon: StorybookIconAsset.dailySwap,
                    title: L10n.tr("daily.moves"),
                    value: "\(level.moves)",
                    metrics: metrics
                )
                detailRow(
                    icon: StorybookIconAsset.dailyGift,
                    title: L10n.tr("daily.reward"),
                    value: L10n.tr("daily.reward_detail"),
                    metrics: metrics
                )
            }
        }
    }

    @ViewBuilder
    private func collectionPreview(metrics: DailyPoseMetrics) -> some View {
        let gems = Array(DailyStreakGem.allCases)
        if metrics.family == .compactPortrait {
            VStack(spacing: 8) {
                previewGemRow(Array(gems.prefix(5)), metrics: metrics)
                previewGemRow(Array(gems.suffix(5)), metrics: metrics)
            }
        } else {
            previewGemRow(gems, metrics: metrics)
        }
    }

    private func previewGemRow(_ gems: [DailyStreakGem], metrics: DailyPoseMetrics) -> some View {
        HStack(spacing: metrics.family == .largePortrait ? 8 : 6) {
            ForEach(gems) { gem in
                Image(gem.assetName)
                    .resizable()
                    .scaledToFit()
                    .frame(width: metrics.collectionPreviewGem, height: metrics.collectionPreviewGem)
                    .opacity(gem.rawValue <= progress.displayedDailyStampCount ? 1 : 0.22)
                    .saturation(gem.rawValue <= progress.displayedDailyStampCount ? 1 : 0.2)
            }
        }
        .frame(maxWidth: .infinity)
    }

    private func stampPreview(gem: DailyStreakGem, metrics: DailyPoseMetrics) -> some View {
        let side: CGFloat = metrics.compactChrome ? 52 : (metrics.family == .largePortrait ? 88 : 64)
        return ZStack {
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .fill(Color(red: 0.08, green: 0.11, blue: 0.24))
                .overlay {
                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                        .strokeBorder(Color(red: 0.86, green: 0.70, blue: 0.32).opacity(0.85), lineWidth: 1.5)
                }
                .frame(width: side, height: side)
            Image(gem.assetName)
                .resizable()
                .scaledToFit()
                .frame(width: side * 0.72, height: side * 0.72)
                .opacity(progress.displayedDailyStampCount > 0 ? 1 : 0.45)
        }
    }

    private func detailRow(icon: String, title: String, value: String, metrics: DailyPoseMetrics) -> some View {
        HStack(alignment: .top, spacing: 12) {
            StorybookIcon(name: icon, size: metrics.detailIcon)

            VStack(alignment: .leading, spacing: 3) {
                Text(title)
                    .font(.system(size: metrics.compactChrome ? 12 : 13, weight: .bold, design: .serif))
                    .foregroundStyle(.white.opacity(0.55))
                Text(value)
                    .font(.system(size: metrics.compactChrome ? 15 : 17, weight: .semibold, design: .serif))
                    .foregroundStyle(.white)
                    .monospacedDigit()
                    .fixedSize(horizontal: false, vertical: true)
            }

            Spacer(minLength: 0)
        }
    }

    private func playButton(metrics: DailyPoseMetrics) -> some View {
        StorybookPrimaryButton {
            progress.refreshLives()
            guard progress.canPlay else {
                onNoLives?()
                return
            }
            onPlay(level)
        } label: {
            HStack(spacing: 10) {
                StorybookIcon(
                    name: isCleared ? StorybookIconAsset.restart : StorybookIconAsset.play,
                    size: metrics.playButtonIcon
                )
                Text(isCleared ? L10n.tr("daily.replay") : L10n.tr("daily.play"))
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
    }

    /// Today's streak gem: the one to earn before a clear, the one just earned after.
    private var heroGem: DailyStreakGem {
        let conquered = progress.dailyStampCount
        if conquered >= LevelProgressStore.dailyStampSlots {
            return .primordialCrystal
        }
        let todaySlot = isCleared ? max(1, conquered) : conquered + 1
        return DailyStreakGem.at(slot: todaySlot) ?? .ruby
    }

    private var formattedDate: String {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.timeZone = .current
        if language.languageCode == "it" {
            formatter.dateFormat = "dd-MM-yyyy"
        } else {
            formatter.dateFormat = "yyyy-MM-dd"
        }
        return formatter.string(from: Date())
    }
}
