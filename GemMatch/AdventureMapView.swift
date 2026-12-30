import SwiftUI

struct AdventureMapView: View {
    @Bindable var progress: LevelProgressStore
    let onBack: () -> Void
    let onOpenAdventure: (AdventureDefinition) -> Void
    let onOpenLibrary: () -> Void

    var body: some View {
        GeometryReader { geo in
            let canvas = DuoCanvas.resolve(in: geo)
            let metrics = AdventureLayout.metrics(for: canvas.size)
            let placement = AdventureLayout.placement(
                for: canvas.size,
                verticalHinge: canvas.fold?.axis == .vertical,
                horizontalHinge: canvas.fold?.axis == .horizontal
            )

            Group {
                if let fold = canvas.fold, placement == .hingePanes {
                    foldBody(fold: fold, screen: metrics)
                } else {
                    poseBody(metrics: metrics)
                }
            }
            .frame(width: geo.size.width, height: geo.size.height)
        }
    }

    private func poseBody(metrics: AdventurePoseMetrics) -> some View {
        VStack(spacing: 0) {
            header(metrics: metrics)
                .frame(maxWidth: metrics.columnMaxWidth)
                .frame(maxWidth: .infinity)
                .padding(.leading, metrics.contentPaddingLeading)
                .padding(.trailing, metrics.contentPaddingTrailing)
                .padding(.top, metrics.compactChrome ? 8 : 12)
                .padding(.bottom, metrics.compactChrome ? 10 : 14)

            ScrollView(showsIndicators: false) {
                adventureStack(metrics: metrics)
                    .frame(maxWidth: metrics.columnMaxWidth, alignment: .leading)
                    .frame(maxWidth: .infinity)
                    .padding(.leading, metrics.contentPaddingLeading)
                    .padding(.trailing, metrics.contentPaddingTrailing)
                    .padding(.bottom, metrics.scrollBottomInset)
            }
        }
    }

    private func foldBody(fold: DuoFoldPanes, screen: AdventurePoseMetrics) -> some View {
        let playable = AdventureCatalog.all.filter { progress.isAdventurePlayable($0) }
        let locked = AdventureCatalog.all.filter { !progress.isAdventurePlayable($0) }
        return DuoPaneSplit(fold: fold) {
            let metrics = AdventureLayout.fitted(screen, to: fold.first.size)
            VStack(spacing: 0) {
                header(metrics: metrics)
                    .padding(.horizontal, metrics.contentPaddingLeading)
                    .padding(.top, 8)
                    .padding(.bottom, 10)
                ScrollView(showsIndicators: false) {
                    VStack(spacing: metrics.stackSpacing) {
                        LibraryEntryCard(metrics: metrics, action: onOpenLibrary)
                        ForEach(playable) { adventure in
                            adventureCard(adventure, metrics: metrics)
                        }
                    }
                    .padding(.horizontal, metrics.contentPaddingLeading)
                    .padding(.bottom, 16)
                }
            }
        } second: {
            let metrics = AdventureLayout.fitted(screen, to: fold.second.size)
            ScrollView(showsIndicators: false) {
                VStack(spacing: metrics.stackSpacing) {
                    ForEach(locked) { adventure in
                        adventureCard(adventure, metrics: metrics)
                    }
                }
                .padding(.horizontal, metrics.contentPaddingLeading)
                .padding(.top, fold.axis == .vertical ? 18 : 12)
                .padding(.bottom, 16)
            }
        }
    }

    private func adventureStack(metrics: AdventurePoseMetrics) -> some View {
        VStack(spacing: metrics.stackSpacing) {
            LibraryEntryCard(metrics: metrics, action: onOpenLibrary)

            if metrics.usesTwoColumns {
                let columns = [
                    GridItem(.flexible(), spacing: metrics.columnGap),
                    GridItem(.flexible(), spacing: metrics.columnGap)
                ]
                LazyVGrid(columns: columns, spacing: metrics.columnGap) {
                    ForEach(AdventureCatalog.all) { adventure in
                        adventureCard(adventure, metrics: metrics)
                    }
                }
            } else {
                VStack(spacing: metrics.stackSpacing) {
                    ForEach(AdventureCatalog.all) { adventure in
                        adventureCard(adventure, metrics: metrics)
                    }
                }
            }
        }
    }

    private func adventureCard(_ adventure: AdventureDefinition, metrics: AdventurePoseMetrics) -> some View {
        AdventurePathCard(
            adventure: adventure,
            isPlayable: progress.isAdventurePlayable(adventure),
            progressLabel: progressLabel(for: adventure),
            statusText: statusText(for: adventure),
            metrics: metrics
        ) {
            onOpenAdventure(adventure)
        }
    }

    private func header(metrics: AdventurePoseMetrics) -> some View {
        HStack(alignment: .center, spacing: 12) {
            Button(action: onBack) {
                AdventureChevronIcon(size: metrics.chevron, mirrored: false)
                    .frame(width: 44, height: 44)
                    .background(AdventureChrome.night, in: Circle())
                    .overlay {
                        Circle().strokeBorder(AdventureChrome.gold, lineWidth: AdventureChrome.frameWidth)
                    }
            }
            .buttonStyle(PressedButtonStyle())
            .accessibilityLabel(L10n.tr("a11y.back_menu"))

            VStack(alignment: .leading, spacing: 4) {
                Text(L10n.tr("adventures.title"))
                    .font(.system(size: metrics.headerTitleSize, weight: .black, design: .serif))
                    .foregroundStyle(AdventureChrome.ivory)
                    .shadow(color: .black.opacity(0.55), radius: 4, y: 1)
                    .fixedSize(horizontal: false, vertical: true)
                Text(L10n.tr("adventures.subtitle"))
                    .font(.system(size: 14, weight: .medium, design: .serif))
                    .foregroundStyle(AdventureChrome.ivory.opacity(0.92))
                    .shadow(color: .black.opacity(0.45), radius: 3, y: 1)
                    .fixedSize(horizontal: false, vertical: true)
            }

            Spacer(minLength: 8)

            LivesBadge(progress: progress, compact: true)
        }
    }

    private func progressLabel(for adventure: AdventureDefinition) -> String? {
        guard progress.isAdventurePlayable(adventure) else { return nil }
        return "\(progress.totalStars(for: adventure.id))/\(progress.maxStars(for: adventure.id))"
    }

    private func statusText(for adventure: AdventureDefinition) -> String {
        if progress.isAdventurePlayable(adventure) {
            return adventure.subtitle
        }
        if adventure.id == AdventureID.shadowSea {
            return L10n.tr("adventure.shadow.coming")
        }
        if adventure.isFutureStub {
            return L10n.tr("adventure.coming.subtitle")
        }
        if let required = adventure.unlockAfterPrimordialLevel, required > 0 {
            return L10n.trf("adventure.locked.unlock_level", required)
        }
        return L10n.tr("adventure.locked.badge")
    }
}

private struct AdventureChevronIcon: View {
    var size: CGFloat
    var mirrored: Bool

    var body: some View {
        StorybookIcon(name: StorybookIconAsset.chevron, size: size)
            .scaleEffect(x: mirrored ? -1 : 1, y: 1)
            .accessibilityHidden(true)
    }
}

private struct AdventureGoldCardBackground: View {
    var corner: CGFloat
    var locked: Bool

    var body: some View {
        RoundedRectangle(cornerRadius: corner, style: .continuous)
            .fill(
                LinearGradient(
                    colors: locked
                        ? [AdventureChrome.lockedNight, AdventureChrome.lockedNightDeep]
                        : [AdventureChrome.night, AdventureChrome.nightDeep],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                )
            )
    }
}

private struct AdventureGoldFrame: View {
    var corner: CGFloat

    var body: some View {
        RoundedRectangle(cornerRadius: corner, style: .continuous)
            .strokeBorder(AdventureChrome.gold, lineWidth: AdventureChrome.frameWidth)
            .overlay {
                RoundedRectangle(cornerRadius: corner, style: .continuous)
                    .strokeBorder(AdventureChrome.gold.opacity(0.35), lineWidth: 1)
                    .padding(AdventureChrome.frameWidth)
            }
    }
}

private struct LibraryEntryCard: View {
    var metrics: AdventurePoseMetrics
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(alignment: .center, spacing: 16) {
                Image("LibraryBookPrimordial")
                    .resizable()
                    .scaledToFit()
                    .frame(width: metrics.bookWidth, height: metrics.bookHeight)
                    .shadow(color: .black.opacity(0.35), radius: 6, y: 3)

                VStack(alignment: .leading, spacing: 6) {
                    Text(L10n.tr("library.title"))
                        .font(.system(size: 20, weight: .heavy, design: .serif))
                        .foregroundStyle(AdventureChrome.ivory)
                        .shadow(color: .black.opacity(0.45), radius: 4, y: 1)
                        .fixedSize(horizontal: false, vertical: true)

                    Text(L10n.tr("library.entry.subtitle"))
                        .font(.system(size: 13, weight: .semibold, design: .serif))
                        .foregroundStyle(AdventureChrome.ivory.opacity(0.92))
                        .shadow(color: .black.opacity(0.35), radius: 3, y: 1)
                        .fixedSize(horizontal: false, vertical: true)
                }

                Spacer(minLength: 8)

                AdventureChevronIcon(size: metrics.chevron, mirrored: true)
            }
            .padding(.horizontal, metrics.cardPaddingHorizontal)
            .padding(.vertical, metrics.cardPaddingVertical)
            .background {
                AdventureGoldCardBackground(corner: metrics.cardCorner, locked: false)
            }
            .clipShape(RoundedRectangle(cornerRadius: metrics.cardCorner, style: .continuous))
            .overlay {
                AdventureGoldFrame(corner: metrics.cardCorner)
            }
            .contentShape(RoundedRectangle(cornerRadius: metrics.cardCorner, style: .continuous))
            .shadow(color: .black.opacity(0.32), radius: 10, y: 5)
        }
        .buttonStyle(PressedButtonStyle())
        .accessibilityHint(L10n.tr("library.a11y.open_shelf"))
    }
}

private struct AdventurePathCard: View {
    let adventure: AdventureDefinition
    let isPlayable: Bool
    let progressLabel: String?
    let statusText: String
    var metrics: AdventurePoseMetrics
    let action: () -> Void

    private var cardShape: RoundedRectangle {
        RoundedRectangle(cornerRadius: metrics.cardCorner, style: .continuous)
    }

    var body: some View {
        Button(action: action) {
            HStack(alignment: .center, spacing: 16) {
                adventureIcon

                VStack(alignment: .leading, spacing: 6) {
                    if adventure.shouldSpoilTitle {
                        MysteryAdventureTitle()
                    } else {
                        Text(adventure.title)
                            .font(.system(size: 20, weight: .heavy, design: .serif))
                            .foregroundStyle(AdventureChrome.ivory)
                            .shadow(color: .black.opacity(0.45), radius: 4, y: 1)
                            .fixedSize(horizontal: false, vertical: true)
                    }

                    Text(statusText)
                        .font(.system(size: 13, weight: .semibold, design: .serif))
                        .foregroundStyle(AdventureChrome.ivory)
                        .shadow(color: .black.opacity(0.35), radius: 3, y: 1)
                        .fixedSize(horizontal: false, vertical: true)

                    if let progressLabel {
                        HStack(spacing: 4) {
                            StorybookIcon(name: StorybookIconAsset.stars, size: StorybookIconMetrics.stars)
                            Text(progressLabel)
                                .font(.system(size: 12, weight: .bold, design: .serif))
                                .foregroundStyle(AdventureChrome.gold)
                                .monospacedDigit()
                        }
                        .padding(.horizontal, 10)
                        .padding(.vertical, 4)
                        .background(AdventureChrome.nightDeep, in: Capsule())
                        .overlay {
                            Capsule().strokeBorder(AdventureChrome.gold, lineWidth: 1.5)
                        }
                    }
                }

                Spacer(minLength: 8)

                if isPlayable {
                    AdventureChevronIcon(size: metrics.chevron, mirrored: true)
                } else {
                    StorybookIcon(name: AdventureIconAsset.lock, size: metrics.lockIcon)
                }
            }
            .padding(.horizontal, metrics.cardPaddingHorizontal)
            .padding(.vertical, metrics.cardPaddingVertical)
            .background { cardBackdrop }
            .clipShape(cardShape)
            .overlay {
                AdventureGoldFrame(corner: metrics.cardCorner)
            }
            .contentShape(cardShape)
            .shadow(color: .black.opacity(0.32), radius: 10, y: 5)
        }
        .buttonStyle(PressedButtonStyle())
        .contentShape(cardShape)
    }

    @ViewBuilder
    private var cardBackdrop: some View {
        ZStack {
            if isPlayable, let backdrop = adventure.tileBackdrop {
                Image(backdrop)
                    .resizable()
                    .scaledToFill()
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .clipped()
                    .overlay {
                        LinearGradient(
                            colors: [
                                AdventureChrome.nightDeep.opacity(0.88),
                                AdventureChrome.night.opacity(0.55),
                                AdventureChrome.nightDeep.opacity(0.18)
                            ],
                            startPoint: .leading,
                            endPoint: .trailing
                        )
                    }
            } else {
                AdventureGoldCardBackground(corner: metrics.cardCorner, locked: !isPlayable)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .clipped()
        .allowsHitTesting(false)
    }

    @ViewBuilder
    private var adventureIcon: some View {
        ZStack {
            Circle()
                .fill(
                    RadialGradient(
                        colors: [AdventureChrome.lockedNight, AdventureChrome.night],
                        center: UnitPoint(x: 0.35, y: 0.30),
                        startRadius: 4,
                        endRadius: metrics.portraitSide * 0.7
                    )
                )
            Circle()
                .strokeBorder(AdventureChrome.gold, lineWidth: AdventureChrome.portraitRing)

            switch adventure.id {
            case AdventureID.primordial:
                Image("LiraFace")
                    .resizable()
                    .scaledToFill()
                    .frame(width: metrics.portraitSide, height: metrics.portraitSide)
                    .clipShape(Circle())
            case AdventureID.shadowSea:
                Image("GianduFace")
                    .resizable()
                    .scaledToFill()
                    .frame(width: metrics.portraitSide, height: metrics.portraitSide)
                    .clipShape(Circle())
            case AdventureID.emberPeaks:
                Image(AdventureIconAsset.flame)
                    .resizable()
                    .scaledToFill()
                    .frame(width: metrics.portraitSide, height: metrics.portraitSide)
                    .clipShape(Circle())
            case AdventureID.jadeGrove:
                Image(AdventureIconAsset.leaf)
                    .resizable()
                    .scaledToFill()
                    .frame(width: metrics.portraitSide, height: metrics.portraitSide)
                    .clipShape(Circle())
            default:
                EmptyView()
            }
        }
        .frame(width: metrics.portraitSide, height: metrics.portraitSide)
    }
}

/// Soft sealed-name glyphs — hints a story without revealing its title.
private struct MysteryAdventureTitle: View {
    @State private var shimmer = false

    private let barWidths: [CGFloat] = [11, 17, 9, 15, 12, 18, 10]

    var body: some View {
        VStack(alignment: .leading, spacing: 7) {
            HStack(spacing: 7) {
                AdventureSparkleMark()
                    .fill(AdventureChrome.gold)
                    .frame(width: 14, height: 14)
                    .opacity(shimmer ? 1 : 0.72)

                ZStack(alignment: .leading) {
                    HStack(spacing: 4) {
                        ForEach(Array(barWidths.enumerated()), id: \.offset) { _, width in
                            Capsule()
                                .fill(AdventureChrome.gold.opacity(0.42))
                                .frame(width: width, height: 10)
                        }
                    }

                    Capsule()
                        .fill(
                            LinearGradient(
                                colors: [
                                    .clear,
                                    AdventureChrome.ivory.opacity(0.45),
                                    .clear
                                ],
                                startPoint: .leading,
                                endPoint: .trailing
                            )
                        )
                        .frame(width: 36, height: 14)
                        .offset(x: shimmer ? 92 : -28)
                        .blur(radius: 1.5)
                }
                .frame(height: 14)
                .clipShape(Capsule())
            }

            Text(L10n.tr("adventure.spoiler.title"))
                .font(.system(size: 12, weight: .semibold, design: .serif))
                .foregroundStyle(AdventureChrome.ivory.opacity(0.86))
                .tracking(0.6)
                .fixedSize(horizontal: false, vertical: true)
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(L10n.tr("adventure.coming.badge"))
        .onAppear {
            withAnimation(.easeInOut(duration: 2.4).repeatForever(autoreverses: true)) {
                shimmer = true
            }
        }
    }
}

/// Four-point gold mark drawn in-app for the sealed story name.
private struct AdventureSparkleMark: Shape {
    func path(in rect: CGRect) -> Path {
        var path = Path()
        let center = CGPoint(x: rect.midX, y: rect.midY)
        let outer = min(rect.width, rect.height) / 2
        let inner = outer * 0.38
        for index in 0..<8 {
            let angle = Double(index) * .pi / 4 - .pi / 2
            let radius = index.isMultiple(of: 2) ? outer : inner
            let point = CGPoint(
                x: center.x + CGFloat(cos(angle)) * radius,
                y: center.y + CGFloat(sin(angle)) * radius
            )
            if index == 0 {
                path.move(to: point)
            } else {
                path.addLine(to: point)
            }
        }
        path.closeSubpath()
        return path
    }
}
