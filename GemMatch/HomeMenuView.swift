import SwiftUI

struct HomeMenuView: View {
    @Bindable var progress: LevelProgressStore
    let onContinue: () -> Void
    let onLevels: () -> Void
    let onDaily: () -> Void
    let onShop: () -> Void
    let onTutorial: () -> Void
    let onSettings: () -> Void
    var onGameCenter: (() -> Void)? = nil
    var onNoLives: (() -> Void)? = nil

    var body: some View {
        GeometryReader { geo in
            let canvas = DuoCanvas.resolve(in: geo)
            Group {
                if let fold = canvas.fold {
                    foldHome(fold: fold)
                } else if canvas.usesSplitHub {
                    landscapeHome(canvas: canvas)
                } else {
                    stackedHome(short: canvas.isShort)
                }
            }
            .frame(width: geo.size.width, height: geo.size.height)
        }
    }

    private func stackedHome(short: Bool) -> some View {
        VStack(spacing: 0) {
            topBar
                .padding(.horizontal, 20)
                .padding(.top, short ? 4 : 8)

            Spacer(minLength: short ? 4 : 12)

            brandHero(compact: short)
                .padding(.horizontal, 24)

            Spacer(minLength: short ? 8 : 20)

            primaryCTA
                .padding(.horizontal, 28)

            dock
                .padding(.horizontal, 20)
                .padding(.top, short ? 8 : 14)
                .padding(.bottom, short ? 8 : 12)
        }
    }

    @ViewBuilder
    private func foldHome(fold: DuoFoldPanes) -> some View {
        if fold.axis == .vertical {
            DuoPaneSplit(fold: fold) {
                VStack(spacing: 0) {
                    HStack {
                        livesAndStars
                        Spacer()
                    }
                    .padding(.horizontal, 20)
                    .padding(.top, 10)

                    Spacer(minLength: 8)
                    brandHero(compact: true)
                        .padding(.horizontal, 18)
                    Spacer(minLength: 8)
                }
            } second: {
                VStack(spacing: 0) {
                    HStack {
                        Spacer()
                        if let onGameCenter {
                            hubIconButton(systemImage: "gamecontroller.fill", action: onGameCenter)
                        }
                        hubIconButton(systemImage: "gearshape.fill", action: onSettings)
                    }
                    .padding(.horizontal, 20)
                    .padding(.top, 10)

                    Spacer(minLength: 12)
                    primaryCTA
                        .padding(.horizontal, 22)
                    dock
                        .padding(.horizontal, 16)
                        .padding(.top, 14)
                    Spacer(minLength: 12)
                }
            }
        } else {
            DuoPaneSplit(fold: fold) {
                VStack(spacing: 0) {
                    topBar
                        .padding(.horizontal, 20)
                        .padding(.top, 6)
                    Spacer(minLength: 4)
                    brandHero(compact: true)
                        .padding(.horizontal, 24)
                    Spacer(minLength: 4)
                }
            } second: {
                VStack(spacing: 0) {
                    Spacer(minLength: 8)
                    primaryCTA
                        .padding(.horizontal, 28)
                    dock
                        .padding(.horizontal, 20)
                        .padding(.top, 10)
                    Spacer(minLength: 8)
                }
            }
        }
    }

    private func landscapeHome(canvas: DuoCanvas) -> some View {
        VStack(spacing: 0) {
            topBar
                .padding(.leading, 28)
                .padding(.trailing, 36)
                .padding(.top, canvas.isShort ? 6 : 12)

            HStack(alignment: .center, spacing: 28) {
                brandHero(compact: canvas.isShort)
                    .frame(maxWidth: .infinity)

                VStack(spacing: canvas.isShort ? 12 : 18) {
                    primaryCTA
                    dock
                }
                .frame(maxWidth: min(460, canvas.size.width * 0.46))
            }
            .padding(.horizontal, 28)
            .padding(.vertical, canvas.isShort ? 8 : 16)
            .frame(maxHeight: .infinity)
        }
    }

    private var livesAndStars: some View {
        HStack(spacing: 12) {
            LivesBadge(progress: progress, compact: true)

            HStack(spacing: 5) {
                Image(systemName: "star.fill")
                    .foregroundStyle(.yellow)
                Text("\(progress.totalStars)/\(progress.maxStars)")
                    .font(.system(size: 13, weight: .bold, design: .rounded))
                    .foregroundStyle(.white.opacity(0.9))
            }
            .padding(.horizontal, 10)
            .padding(.vertical, 7)
            .background(.black.opacity(0.35), in: Capsule())
        }
    }

    private var topBar: some View {
        HStack(spacing: 10) {
            livesAndStars

            Spacer()

            if let onGameCenter {
                hubIconButton(systemImage: "gamecontroller.fill", action: onGameCenter)
            }
            hubIconButton(systemImage: "gearshape.fill", action: onSettings)
        }
    }

    private func brandHero(compact: Bool) -> some View {
        let logo: CGFloat = compact ? 84 : 118
        return VStack(spacing: compact ? 10 : 16) {
            Image("BrandLogo")
                .resizable()
                .scaledToFit()
                .frame(width: logo, height: logo)
                .clipShape(RoundedRectangle(cornerRadius: compact ? 22 : 28, style: .continuous))
                .shadow(color: .orange.opacity(0.45), radius: 22, y: 10)
                .overlay {
                    RoundedRectangle(cornerRadius: compact ? 22 : 28, style: .continuous)
                        .stroke(
                            LinearGradient(
                                colors: [
                                    Color(red: 1.0, green: 0.9, blue: 0.45).opacity(0.7),
                                    Color.orange.opacity(0.25)
                                ],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            ),
                            lineWidth: 1.5
                        )
                }

            Text(L10n.tr("app.name"))
                .font(.system(size: compact ? 32 : 38, weight: .black, design: .rounded))
                .foregroundStyle(.white)
                .minimumScaleFactor(0.75)
                .lineLimit(1)
                .shadow(color: .black.opacity(0.45), radius: 8, y: 3)

            Text(L10n.tr("home.tagline"))
                .font(.system(size: 15, weight: .medium, design: .rounded))
                .foregroundStyle(.white.opacity(0.78))
                .multilineTextAlignment(.center)
                .padding(.horizontal, 12)
        }
    }

    private var primaryCTA: some View {
        Button {
            progress.refreshLives()
            if progress.canPlay {
                onContinue()
            } else {
                onNoLives?()
            }
        } label: {
            VStack(spacing: 4) {
                Text(continueTitle)
                    .font(.system(size: 22, weight: .black, design: .rounded))
                Text(continueSubtitle)
                    .font(.system(size: 12, weight: .semibold, design: .rounded))
                    .opacity(0.88)
                    .lineLimit(2)
                    .minimumScaleFactor(0.85)
                    .multilineTextAlignment(.center)
            }
            .foregroundStyle(.white)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 18)
            .padding(.horizontal, 16)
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
    }

    private var dock: some View {
        HStack(spacing: 0) {
            dockItem(
                title: L10n.tr("home.daily"),
                systemImage: "sun.max.fill",
                badge: progress.isDailyCleared() ? nil : L10n.tr("home.daily_new"),
                action: onDaily
            )
            dockItem(title: L10n.tr("home.adventures"), systemImage: "map.fill", action: onLevels)
            dockItem(title: L10n.tr("home.shop"), systemImage: "cart.fill", action: onShop)
            dockItem(title: L10n.tr("home.how_to_play"), systemImage: "questionmark.circle.fill", action: onTutorial)
        }
        .padding(.vertical, 8)
        .padding(.horizontal, 4)
        .background(.black.opacity(0.42), in: Capsule())
        .overlay {
            Capsule()
                .stroke(Color.white.opacity(0.14), lineWidth: 1)
        }
    }

    private func dockItem(
        title: String,
        systemImage: String,
        badge: String? = nil,
        action: @escaping () -> Void
    ) -> some View {
        Button(action: action) {
            VStack(spacing: 2) {
                ZStack(alignment: .topTrailing) {
                    Image(systemName: systemImage)
                        .font(.system(size: 15, weight: .semibold))
                        .foregroundStyle(.white)
                        .frame(width: 28, height: 24)

                    if badge != nil {
                        Circle()
                            .fill(Color.orange)
                            .frame(width: 7, height: 7)
                            .offset(x: 1, y: -1)
                    }
                }
                Text(title)
                    .font(.system(size: 9, weight: .bold, design: .rounded))
                    .foregroundStyle(.white.opacity(0.75))
                    .lineLimit(1)
                    .minimumScaleFactor(0.75)
                    .multilineTextAlignment(.center)
            }
            .frame(maxWidth: .infinity)
            .contentShape(Rectangle())
        }
        .buttonStyle(PressedButtonStyle())
        .accessibilityLabel(badge.map { "\(title), \($0)" } ?? title)
    }

    private func hubIconButton(systemImage: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: systemImage)
                .font(.system(size: 15, weight: .semibold))
                .foregroundStyle(.white)
                .frame(width: 38, height: 38)
                .background(.black.opacity(0.35), in: Circle())
                .overlay {
                    Circle().stroke(Color.white.opacity(0.12), lineWidth: 1)
                }
        }
        .buttonStyle(PressedButtonStyle())
    }

    private var continueTitle: String {
        let adventureID = progress.resolveContinueAdventureID()
        return progress.hasStartedAdventure(adventureID) ? L10n.tr("home.continue") : L10n.tr("home.play")
    }

    private var continueSubtitle: String {
        if !progress.canPlay {
            if let countdown = progress.nextLifeCountdownText {
                return L10n.trf("home.no_lives_countdown", countdown)
            }
            return L10n.tr("home.no_lives")
        }
        let adventureID = progress.resolveContinueAdventureID()
        let level = progress.continueLevel(for: adventureID)
        let chapter = progress.continueChapter(for: adventureID)
        return L10n.trf("home.continue_progress", chapter.id, level.indexInChapter, level.title)
    }
}
