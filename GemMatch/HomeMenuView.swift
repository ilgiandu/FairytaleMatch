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

            brandSlot(compact: short, horizontalPadding: 24)
                .padding(.top, short ? 4 : 12)
                .padding(.bottom, short ? 8 : 20)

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

                    brandSlot(compact: true, horizontalPadding: 18)
                        .padding(.vertical, 8)
                }
            } second: {
                VStack(spacing: 0) {
                    HStack {
                        Spacer()
                        if let onGameCenter {
                            hubIconButton(
                                icon: StorybookIconAsset.gameCenter,
                                accessibilityLabel: L10n.tr("home.game_center"),
                                action: onGameCenter
                            )
                        }
                        hubIconButton(
                            icon: StorybookIconAsset.settings,
                            accessibilityLabel: L10n.tr("settings.title"),
                            action: onSettings
                        )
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
                    brandSlot(compact: true, horizontalPadding: 24)
                        .padding(.vertical, 4)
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
                brandSlot(compact: canvas.isShort, horizontalPadding: 0)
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
                StorybookIcon(name: StorybookIconAsset.stars, size: StorybookIconMetrics.stars)
                Text("\(progress.totalStars)/\(progress.maxStars)")
                    .font(.system(size: 13, weight: .bold, design: .serif))
                    .foregroundStyle(.white.opacity(0.9))
                    .monospacedDigit()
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
                hubIconButton(
                    icon: StorybookIconAsset.gameCenter,
                    accessibilityLabel: L10n.tr("home.game_center"),
                    action: onGameCenter
                )
            }
            hubIconButton(
                icon: StorybookIconAsset.settings,
                accessibilityLabel: L10n.tr("settings.title"),
                action: onSettings
            )
        }
    }

    private func brandSlot(compact: Bool, horizontalPadding: CGFloat) -> some View {
        GeometryReader { geo in
            let available = CGSize(
                width: max(0, geo.size.width - horizontalPadding * 2),
                height: geo.size.height
            )
            brandHero(
                metrics: HomeBrandLayout.resolve(available: available, compact: compact)
            )
            .frame(width: geo.size.width, height: geo.size.height)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    private func brandHero(metrics: HomeBrandMetrics) -> some View {
        VStack(spacing: metrics.spacing) {
            Image(HomeBrandAsset.hero)
                .renderingMode(.original)
                .resizable()
                .interpolation(.high)
                .scaledToFit()
                .frame(width: metrics.hero.width, height: metrics.hero.height)
                .accessibilityHidden(true)

            Image(HomeBrandAsset.titleLogo)
                .renderingMode(.original)
                .resizable()
                .interpolation(.high)
                .scaledToFit()
                .frame(width: metrics.titleLogo.width, height: metrics.titleLogo.height)
                .accessibilityLabel(L10n.tr("app.name"))
                .accessibilityAddTraits(.isHeader)

            if metrics.showsTagline {
                Text(L10n.tr("home.tagline"))
                    .font(.system(size: 15, weight: .medium, design: .serif))
                    .foregroundStyle(.white.opacity(0.78))
                    .multilineTextAlignment(.center)
                    .lineLimit(2)
                    .minimumScaleFactor(0.85)
                    .padding(.horizontal, 12)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    private var primaryCTA: some View {
        StorybookPrimaryButton(continueTitle, subtitle: continueSubtitle) {
            progress.refreshLives()
            if progress.canPlay {
                onContinue()
            } else {
                onNoLives?()
            }
        }
        .accessibilityLabel("\(continueTitle), \(continueSubtitle)")
    }

    private var dock: some View {
        HStack(spacing: 0) {
            dockItem(
                title: L10n.tr("home.daily"),
                icon: StorybookIconAsset.daily,
                badge: progress.isDailyCleared() ? nil : L10n.tr("home.daily_new"),
                action: onDaily
            )
            dockItem(title: L10n.tr("home.adventures"), icon: StorybookIconAsset.adventures, action: onLevels)
            dockItem(title: L10n.tr("home.shop"), icon: StorybookIconAsset.shop, action: onShop)
            dockItem(title: L10n.tr("home.how_to_play"), icon: StorybookIconAsset.guide, action: onTutorial)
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
        icon: String,
        badge: String? = nil,
        action: @escaping () -> Void
    ) -> some View {
        Button(action: action) {
            VStack(spacing: 2) {
                ZStack(alignment: .topTrailing) {
                    StorybookIcon(name: icon, size: StorybookIconMetrics.dock)

                    if badge != nil {
                        Circle()
                            .fill(Color.orange)
                            .frame(width: 7, height: 7)
                            .offset(x: 1, y: -1)
                    }
                }
                Text(title)
                    .font(.system(size: 9, weight: .bold, design: .serif))
                    .foregroundStyle(.white.opacity(0.75))
                    .lineLimit(1)
                    .minimumScaleFactor(0.75)
                    .multilineTextAlignment(.center)
            }
            .frame(maxWidth: .infinity, minHeight: StorybookIconMetrics.hudTouch)
            .contentShape(Rectangle())
        }
        .buttonStyle(PressedButtonStyle())
        .accessibilityLabel(badge.map { "\(title), \($0)" } ?? title)
    }

    private func hubIconButton(
        icon: String,
        accessibilityLabel: String,
        action: @escaping () -> Void
    ) -> some View {
        Button(action: action) {
            StorybookIcon(name: icon, size: StorybookIconMetrics.hudButton)
                .frame(width: StorybookIconMetrics.hudTouch, height: StorybookIconMetrics.hudTouch)
                .background(.black.opacity(0.35), in: Circle())
                .overlay {
                    Circle().stroke(Color.white.opacity(0.12), lineWidth: 1)
                }
        }
        .buttonStyle(PressedButtonStyle())
        .accessibilityLabel(accessibilityLabel)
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

/// Approved Home artwork. Transparent catalog PNGs, original rendering.
enum HomeBrandAsset {
    static let hero = "HomeHero"
    static let titleLogo = "HomeTitleLogo"
    /// Source pixels of the approved catalog art.
    static let heroAspect: CGFloat = 1297.0 / 1216.0
    static let titleLogoAspect: CGFloat = 1186.0 / 376.0
}

struct HomeBrandMetrics: Equatable {
    var hero: CGSize
    var titleLogo: CGSize
    var spacing: CGFloat
    var showsTagline: Bool

    var stackHeight: CGFloat {
        let tagline = showsTagline ? HomeBrandLayout.taglineBlock + spacing : 0
        return hero.height + spacing + titleLogo.height + tagline
    }
}

/// Sizes the Home hero and title logo inside the free band between HUD and Continua.
enum HomeBrandLayout {
    static let taglineBlock: CGFloat = 40
    static let minLogoHeightRegular: CGFloat = 44
    static let minLogoHeightCompact: CGFloat = 36
    static let maxLogoHeightRegular: CGFloat = 78
    static let maxLogoHeightCompact: CGFloat = 58
    static let maxHeroWidthRegular: CGFloat = 560
    static let maxHeroWidthCompact: CGFloat = 440

    static func resolve(available: CGSize, compact: Bool) -> HomeBrandMetrics {
        let width = max(1, available.width)
        let height = max(1, available.height)
        let spacing: CGFloat = compact ? 8 : 12
        let minLogoH = compact ? minLogoHeightCompact : minLogoHeightRegular
        let maxLogoH = compact ? maxLogoHeightCompact : maxLogoHeightRegular
        let maxHeroW = min(width, compact ? maxHeroWidthCompact : maxHeroWidthRegular)

        var logo = fittedLogo(
            width: width,
            minHeight: minLogoH,
            maxHeight: maxLogoH,
            compact: compact
        )
        logo = prioritizedLogo(logo, availableHeight: height, spacing: spacing, width: width)

        func heroFit(maxHeight: CGFloat) -> CGSize {
            fit(
                aspect: HomeBrandAsset.heroAspect,
                maxWidth: maxHeroW,
                maxHeight: max(1, maxHeight)
            )
        }

        let taglineReserve = taglineBlock + spacing
        let heroWithTagline = heroFit(maxHeight: height - logo.height - spacing - taglineReserve)
        let taglineFits = height >= (compact ? 300 : 340)
            && heroWithTagline.height + spacing + logo.height + taglineReserve <= height + 0.5
            && heroWithTagline.height >= logo.height * 2.05
            && heroWithTagline.width >= maxHeroW * 0.72

        if taglineFits {
            return HomeBrandMetrics(
                hero: heroWithTagline,
                titleLogo: logo,
                spacing: spacing,
                showsTagline: true
            )
        }

        var hero = heroFit(maxHeight: height - logo.height - spacing)
        let total = hero.height + spacing + logo.height
        if total > height {
            let scale = height / total
            hero = CGSize(width: hero.width * scale, height: hero.height * scale)
            logo = CGSize(width: logo.width * scale, height: logo.height * scale)
        }

        return HomeBrandMetrics(
            hero: hero,
            titleLogo: logo,
            spacing: spacing,
            showsTagline: false
        )
    }

    private static func fittedLogo(
        width: CGFloat,
        minHeight: CGFloat,
        maxHeight: CGFloat,
        compact: Bool
    ) -> CGSize {
        let widthShare: CGFloat = compact ? 0.86 : 0.90
        var logoW = min(width, width * widthShare)
        var logoH = logoW / HomeBrandAsset.titleLogoAspect
        if logoH > maxHeight {
            logoH = maxHeight
            logoW = min(width, logoH * HomeBrandAsset.titleLogoAspect)
            logoH = logoW / HomeBrandAsset.titleLogoAspect
        }
        if logoH < minHeight {
            logoH = min(minHeight, maxHeight)
            logoW = min(width, logoH * HomeBrandAsset.titleLogoAspect)
            logoH = logoW / HomeBrandAsset.titleLogoAspect
        }
        return CGSize(width: logoW, height: logoH)
    }

    /// On a short pane, shrink the logo before the hero so the illustration stays the protagonist.
    private static func prioritizedLogo(
        _ logo: CGSize,
        availableHeight: CGFloat,
        spacing: CGFloat,
        width: CGFloat
    ) -> CGSize {
        let heroFloor = logo.height * 1.2
        let needed = heroFloor + spacing + logo.height
        guard needed > availableHeight else { return logo }
        let targetHeight = max(28, (availableHeight - spacing) / 2.2)
        let logoW = min(width, targetHeight * HomeBrandAsset.titleLogoAspect)
        let logoH = logoW / HomeBrandAsset.titleLogoAspect
        return CGSize(width: logoW, height: logoH)
    }

    private static func fit(aspect: CGFloat, maxWidth: CGFloat, maxHeight: CGFloat) -> CGSize {
        var width = maxWidth
        var height = width / aspect
        if height > maxHeight {
            height = maxHeight
            width = height * aspect
        }
        return CGSize(width: width, height: height)
    }
}
