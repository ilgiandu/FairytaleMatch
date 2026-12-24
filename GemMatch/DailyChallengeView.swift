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
    private let corner: CGFloat = 24

    var body: some View {
        GeometryReader { geo in
            let canvas = DuoCanvas.resolve(in: geo)
            Group {
                if let fold = canvas.fold {
                    foldBody(fold: fold, canvas: canvas)
                } else {
                    VStack(spacing: 0) {
                        header(compact: canvas.isShort)
                            .padding(.leading, canvas.isRegularWidth ? 28 : 20)
                            .padding(.trailing, canvas.isRegularWidth ? 36 : 28)
                            .padding(.top, canvas.isShort ? 4 : 8)
                            .padding(.bottom, canvas.isShort ? 8 : 12)

                        if canvas.usesSplitHub {
                            landscapeBody
                                .frame(maxWidth: .infinity, maxHeight: .infinity)
                        } else if canvas.isShort {
                            compactBody
                        } else {
                            stackedBody
                        }
                    }
                }
            }
            .frame(width: geo.size.width, height: geo.size.height)
        }
        .onAppear {
            progress.refreshDailyStampStreak()
        }
    }

    private var stackedBody: some View {
        ScrollView {
            VStack(spacing: 18) {
                heroCard(compact: false)
                stampCard(compact: false)
                detailsCard(compact: false)
                playButton(compact: false)
            }
            .padding(.horizontal, 20)
            .padding(.bottom, 28)
        }
    }

    private var compactBody: some View {
        VStack(spacing: 0) {
            ScrollView {
                VStack(spacing: 8) {
                    heroCard(compact: true)
                    stampCard(compact: true)
                    detailsCard(compact: true)
                }
                .padding(.horizontal, 20)
                .padding(.bottom, 8)
            }

            playButton(compact: true)
                .padding(.horizontal, 20)
                .padding(.top, 6)
                .padding(.bottom, 10)
        }
    }

    private func foldBody(fold: DuoFoldPanes, canvas: DuoCanvas) -> some View {
        DuoPaneSplit(fold: fold) {
            VStack(spacing: 0) {
                header(compact: true)
                    .padding(.horizontal, 16)
                    .padding(.top, 6)
                    .padding(.bottom, 8)
                ScrollView(showsIndicators: false) {
                    VStack(spacing: 10) {
                        heroCard(compact: true)
                        stampCard(compact: true)
                    }
                    .padding(.horizontal, 16)
                    .padding(.bottom, 12)
                }
            }
        } second: {
            VStack(spacing: 12) {
                detailsCard(compact: fold.axis == .horizontal || canvas.isShort)
                Spacer(minLength: 0)
                playButton(compact: true)
            }
            .padding(.top, fold.axis == .vertical ? 16 : 8)
            .padding(.horizontal, 16)
            .padding(.bottom, 12)
        }
    }

    private var landscapeBody: some View {
        HStack(alignment: .top, spacing: 20) {
            VStack(spacing: 16) {
                heroCard(compact: false, fillsHeight: true)
                stampCard(compact: false, fillsHeight: true)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)

            VStack(spacing: 16) {
                detailsCard(compact: false, fillsHeight: true)
                playButton(compact: false)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
        .padding(.horizontal, 28)
        .padding(.bottom, 20)
    }

    private func header(compact: Bool) -> some View {
        HStack(alignment: .center, spacing: 12) {
            Button(action: onBack) {
                Image(systemName: "chevron.left")
                    .font(.system(size: 17, weight: .bold))
                    .foregroundStyle(.white)
                    .frame(width: 44, height: 44)
                    .background(.black.opacity(0.35), in: Circle())
            }
            .buttonStyle(PressedButtonStyle())
            .accessibilityLabel(L10n.tr("a11y.back_menu"))

            VStack(alignment: .leading, spacing: 4) {
                Text(L10n.tr("daily.title"))
                    .font(.system(size: compact ? 26 : 30, weight: .black, design: .rounded))
                    .foregroundStyle(.white)
                Text(L10n.tr("daily.subtitle"))
                    .font(.system(size: 14, weight: .medium, design: .rounded))
                    .foregroundStyle(.white.opacity(0.7))
                    .lineLimit(2)
            }

            Spacer()

            LivesBadge(progress: progress, compact: true)
        }
    }

    private func heroCard(compact: Bool, fillsHeight: Bool = false) -> some View {
        HStack(alignment: fillsHeight ? .center : .top, spacing: compact ? 12 : 16) {
            ZStack {
                Circle()
                    .fill(.black.opacity(0.25))
                    .overlay {
                        Circle()
                            .strokeBorder(
                                LinearGradient(
                                    colors: [
                                        Color(red: 1.0, green: 0.86, blue: 0.45).opacity(0.7),
                                        Color.orange.opacity(0.35)
                                    ],
                                    startPoint: .topLeading,
                                    endPoint: .bottomTrailing
                                ),
                                lineWidth: 1.5
                            )
                    }
                    .shadow(color: .black.opacity(0.35), radius: 6, y: 3)

                Image(heroGem.assetName)
                    .resizable()
                    .scaledToFit()
                    .padding(compact ? 10 : 14)
            }
            .frame(width: compact ? 64 : (fillsHeight ? 108 : 84), height: compact ? 64 : (fillsHeight ? 108 : 84))

            VStack(alignment: .leading, spacing: compact ? 5 : 8) {
                HStack(spacing: 8) {
                    Text(formattedDate)
                        .font(.system(size: 12, weight: .bold, design: .rounded))
                        .foregroundStyle(Color(red: 1.0, green: 0.86, blue: 0.45).opacity(0.95))
                        .padding(.horizontal, 9)
                        .padding(.vertical, 4)
                        .background(.black.opacity(0.35), in: Capsule())

                    if isCleared {
                        Label(L10n.tr("daily.completed"), systemImage: "checkmark.seal.fill")
                            .font(.system(size: 12, weight: .bold, design: .rounded))
                            .foregroundStyle(.green)
                            .padding(.horizontal, 9)
                            .padding(.vertical, 4)
                            .background(.black.opacity(0.35), in: Capsule())
                    }
                }

                Text(level.title)
                    .font(.system(size: compact ? 18 : (fillsHeight ? 24 : 20), weight: .heavy, design: .rounded))
                    .foregroundStyle(.white)
                    .shadow(color: .black.opacity(0.45), radius: 4, y: 1)
                    .lineLimit(2)
                    .minimumScaleFactor(0.85)

                Text(level.hint)
                    .font(.system(size: compact ? 12 : (fillsHeight ? 15 : 13), weight: .semibold, design: .rounded))
                    .foregroundStyle(.white.opacity(0.78))
                    .shadow(color: .black.opacity(0.35), radius: 3, y: 1)
                    .fixedSize(horizontal: false, vertical: true)

                if isCleared {
                    HStack(spacing: 6) {
                        Text(L10n.tr("daily.best_stars"))
                            .font(.system(size: 12, weight: .bold, design: .rounded))
                            .foregroundStyle(.white.opacity(0.7))
                        StarsView(filled: progress.dailyStars(), size: 13, spacing: 3)
                    }
                }
            }

            Spacer(minLength: 0)
        }
        .padding(.horizontal, compact ? 12 : 16)
        .padding(.vertical, compact ? 10 : (fillsHeight ? 22 : 15))
        .frame(maxWidth: .infinity, maxHeight: fillsHeight ? .infinity : nil, alignment: fillsHeight ? .leading : .topLeading)
        .background { heroBackdrop }
        .clipShape(RoundedRectangle(cornerRadius: corner, style: .continuous))
        .contentShape(RoundedRectangle(cornerRadius: corner, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: corner, style: .continuous)
                .strokeBorder(heroBorder, lineWidth: 1)
        }
        .shadow(color: .black.opacity(0.28), radius: 10, y: 5)
    }

    private var heroBackdrop: some View {
        ZStack {
            Image("PlayScenePrimordial")
                .resizable()
                .scaledToFill()
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .clipped()
                .overlay {
                    LinearGradient(
                        colors: [
                            Color.black.opacity(0.48),
                            Color.black.opacity(0.32),
                            Color.orange.opacity(0.22)
                        ],
                        startPoint: .leading,
                        endPoint: .trailing
                    )
                }
                .allowsHitTesting(false)
        }
    }

    private var heroBorder: LinearGradient {
        LinearGradient(
            colors: [
                Color.white.opacity(0.28),
                Color.orange.opacity(0.35),
                Color.white.opacity(0.12)
            ],
            startPoint: .topLeading,
            endPoint: .bottomTrailing
        )
    }

    private func stampCard(compact: Bool, fillsHeight: Bool = false) -> some View {
        let previewGem = DailyStreakGem.at(slot: max(1, min(progress.displayedDailyStampCount, LevelProgressStore.dailyStampSlots)))
            ?? .ruby
        return Button {
            onOpenStamps?()
        } label: {
            Group {
                if fillsHeight {
                    VStack(alignment: .leading, spacing: 16) {
                        HStack(spacing: 16) {
                            stampPreview(gem: previewGem, compact: false, large: true)
                            VStack(alignment: .leading, spacing: 6) {
                                Text(L10n.tr("daily.stamp.title"))
                                    .font(.system(size: 20, weight: .heavy, design: .rounded))
                                    .foregroundStyle(.white)
                                    .shadow(color: .black.opacity(0.45), radius: 4, y: 1)
                                Text(L10n.trf("daily.stamp.progress", progress.displayedDailyStampCount, LevelProgressStore.dailyStampSlots))
                                    .font(.system(size: 14, weight: .semibold, design: .rounded))
                                    .foregroundStyle(.white.opacity(0.78))
                            }
                            Spacer(minLength: 0)
                            Image(systemName: "chevron.right")
                                .font(.system(size: 14, weight: .bold))
                                .foregroundStyle(.white.opacity(0.5))
                        }

                        Spacer(minLength: 8)

                        LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 10), count: 5), spacing: 12) {
                            ForEach(DailyStreakGem.allCases) { gem in
                                Image(gem.assetName)
                                    .resizable()
                                    .scaledToFit()
                                    .frame(height: 36)
                                    .opacity(gem.rawValue <= progress.displayedDailyStampCount ? 1 : 0.22)
                                    .saturation(gem.rawValue <= progress.displayedDailyStampCount ? 1 : 0.2)
                            }
                        }

                        Spacer(minLength: 4)
                    }
                } else {
                    HStack(spacing: compact ? 12 : 16) {
                        stampPreview(gem: previewGem, compact: compact, large: false)

                        VStack(alignment: .leading, spacing: compact ? 4 : 6) {
                            Text(L10n.tr("daily.stamp.title"))
                                .font(.system(size: compact ? 16 : 18, weight: .heavy, design: .rounded))
                                .foregroundStyle(.white)
                                .shadow(color: .black.opacity(0.45), radius: 4, y: 1)

                            Text(L10n.trf("daily.stamp.progress", progress.displayedDailyStampCount, LevelProgressStore.dailyStampSlots))
                                .font(.system(size: 13, weight: .semibold, design: .rounded))
                                .foregroundStyle(.white.opacity(0.78))

                            if !compact {
                                HStack(spacing: 4) {
                                    ForEach(DailyStreakGem.allCases) { gem in
                                        Image(gem.assetName)
                                            .resizable()
                                            .scaledToFit()
                                            .frame(height: 14)
                                            .opacity(gem.rawValue <= progress.displayedDailyStampCount ? 1 : 0.22)
                                            .saturation(gem.rawValue <= progress.displayedDailyStampCount ? 1 : 0.2)
                                    }
                                }
                                .padding(.top, 2)
                            }
                        }

                        Spacer(minLength: 0)

                        Image(systemName: "chevron.right")
                            .font(.system(size: 14, weight: .bold))
                            .foregroundStyle(.white.opacity(0.5))
                    }
                }
            }
            .padding(.horizontal, compact ? 12 : 16)
            .padding(.vertical, compact ? 10 : (fillsHeight ? 20 : 15))
            .frame(maxWidth: .infinity, maxHeight: fillsHeight ? .infinity : nil, alignment: .leading)
            .background {
                RoundedRectangle(cornerRadius: corner, style: .continuous)
                    .fill(.black.opacity(0.38))
                    .overlay {
                        RoundedRectangle(cornerRadius: corner, style: .continuous)
                            .strokeBorder(
                                LinearGradient(
                                    colors: [
                                        Color(red: 1.0, green: 0.86, blue: 0.45).opacity(0.35),
                                        Color.white.opacity(0.1)
                                    ],
                                    startPoint: .topLeading,
                                    endPoint: .bottomTrailing
                                ),
                                lineWidth: 1
                            )
                    }
            }
            .clipShape(RoundedRectangle(cornerRadius: corner, style: .continuous))
            .contentShape(RoundedRectangle(cornerRadius: corner, style: .continuous))
            .shadow(color: .black.opacity(0.28), radius: 10, y: 5)
        }
        .buttonStyle(PressedButtonStyle())
    }

    private func detailsCard(compact: Bool, fillsHeight: Bool = false) -> some View {
        VStack(alignment: .leading, spacing: compact ? 8 : 14) {
            if !compact {
                Text(L10n.tr("daily.details_section"))
                    .font(.system(size: 13, weight: .bold, design: .rounded))
                    .foregroundStyle(.white.opacity(0.55))
                    .padding(.horizontal, 4)
            }

            VStack(alignment: .leading, spacing: compact ? 8 : 14) {
                detailRow(icon: "flag.checkered", title: L10n.tr("daily.objective"), value: level.goal.detail, large: fillsHeight)
                if fillsHeight { Spacer(minLength: 8) }
                detailRow(icon: "arrow.left.arrow.right", title: L10n.tr("daily.moves"), value: "\(level.moves)", large: fillsHeight)
                if fillsHeight { Spacer(minLength: 8) }
                detailRow(icon: "gift.fill", title: L10n.tr("daily.reward"), value: L10n.tr("daily.reward_detail"), large: fillsHeight)
            }
            .padding(compact ? 12 : (fillsHeight ? 22 : 16))
            .frame(maxWidth: .infinity, maxHeight: fillsHeight ? .infinity : nil, alignment: .topLeading)
            .background {
                RoundedRectangle(cornerRadius: corner, style: .continuous)
                    .fill(.black.opacity(0.38))
                    .overlay {
                        RoundedRectangle(cornerRadius: corner, style: .continuous)
                            .strokeBorder(Color.white.opacity(0.12), lineWidth: 1)
                    }
            }
        }
        .frame(maxHeight: fillsHeight ? .infinity : nil, alignment: .top)
    }

    private func stampPreview(gem: DailyStreakGem, compact: Bool, large: Bool) -> some View {
        ZStack {
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .fill(.black.opacity(0.28))
                .frame(width: compact ? 46 : (large ? 72 : 58), height: compact ? 46 : (large ? 72 : 58))
            Image(gem.assetName)
                .resizable()
                .scaledToFit()
                .frame(width: compact ? 32 : (large ? 52 : 42), height: compact ? 32 : (large ? 52 : 42))
                .opacity(progress.displayedDailyStampCount > 0 ? 1 : 0.45)
        }
    }

    private func detailRow(icon: String, title: String, value: String, large: Bool = false) -> some View {
        HStack(alignment: .top, spacing: 12) {
            Image(systemName: icon)
                .font(.system(size: large ? 20 : 15, weight: .bold))
                .foregroundStyle(Color(red: 1.0, green: 0.78, blue: 0.35))
                .frame(width: large ? 28 : 24, height: large ? 28 : 24)

            VStack(alignment: .leading, spacing: 3) {
                Text(title)
                    .font(.system(size: large ? 13 : 12, weight: .bold, design: .rounded))
                    .foregroundStyle(.white.opacity(0.5))
                Text(value)
                    .font(.system(size: large ? 20 : 15, weight: .semibold, design: .rounded))
                    .foregroundStyle(.white)
                    .fixedSize(horizontal: false, vertical: true)
            }

            Spacer(minLength: 0)
        }
    }

    private func playButton(compact: Bool) -> some View {
        Button {
            progress.refreshLives()
            guard progress.canPlay else {
                onNoLives?()
                return
            }
            onPlay(level)
        } label: {
            HStack(spacing: 10) {
                Image(systemName: isCleared ? "arrow.clockwise" : "play.fill")
                    .font(.system(size: 16, weight: .bold))
                Text(isCleared ? L10n.tr("daily.replay") : L10n.tr("daily.play"))
                    .font(.system(size: 18, weight: .black, design: .rounded))
            }
            .foregroundStyle(.white)
            .frame(maxWidth: .infinity)
            .padding(.vertical, compact ? 14 : 18)
            .background(
                LinearGradient(
                    colors: [
                        Color(red: 1.0, green: 0.72, blue: 0.28),
                        Color(red: 0.95, green: 0.35, blue: 0.4)
                    ],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                ),
                in: RoundedRectangle(cornerRadius: 22, style: .continuous)
            )
            .overlay {
                RoundedRectangle(cornerRadius: 22, style: .continuous)
                    .stroke(Color.white.opacity(0.28), lineWidth: 1)
            }
            .shadow(color: Color.orange.opacity(0.4), radius: 16, y: 8)
        }
        .buttonStyle(PressedButtonStyle())
        .padding(.top, 2)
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
