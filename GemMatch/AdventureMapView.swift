import SwiftUI

struct AdventureMapView: View {
    @Bindable var progress: LevelProgressStore
    let onBack: () -> Void
    let onOpenAdventure: (AdventureDefinition) -> Void
    let onOpenLibrary: () -> Void

    var body: some View {
        GeometryReader { geo in
            let canvas = DuoCanvas.resolve(in: geo)
            let columns = canvas.isRegularWidth
                ? [GridItem(.flexible(), spacing: 16), GridItem(.flexible(), spacing: 16)]
                : [GridItem(.flexible())]

            Group {
                if let fold = canvas.fold {
                    foldBody(fold: fold)
                } else {
                    VStack(spacing: 0) {
                        header
                            .padding(.leading, canvas.isRegularWidth ? 28 : 20)
                            .padding(.trailing, canvas.isRegularWidth ? 36 : 20)
                            .padding(.top, 8)
                            .padding(.bottom, 12)

                        ScrollView {
                            adventureStack(columns: columns)
                                .padding(.horizontal, canvas.isRegularWidth ? 28 : 20)
                                .padding(.bottom, 28)
                        }
                    }
                }
            }
            .frame(width: geo.size.width, height: geo.size.height)
        }
    }

    private func foldBody(fold: DuoFoldPanes) -> some View {
        let playable = AdventureCatalog.all.filter { progress.isAdventurePlayable($0) }
        let locked = AdventureCatalog.all.filter { !progress.isAdventurePlayable($0) }
        return DuoPaneSplit(fold: fold) {
            VStack(spacing: 0) {
                header
                    .padding(.horizontal, 16)
                    .padding(.top, 8)
                    .padding(.bottom, 10)
                ScrollView {
                    VStack(spacing: 14) {
                        LibraryEntryCard(action: onOpenLibrary)
                        ForEach(playable) { adventure in
                            adventureCard(adventure)
                        }
                    }
                    .padding(.horizontal, 16)
                    .padding(.bottom, 16)
                }
            }
        } second: {
            ScrollView {
                VStack(spacing: 14) {
                    ForEach(locked) { adventure in
                        adventureCard(adventure)
                    }
                }
                .padding(.horizontal, 16)
                .padding(.top, fold.axis == .vertical ? 18 : 12)
                .padding(.bottom, 16)
            }
        }
    }

    private func adventureStack(columns: [GridItem]) -> some View {
        VStack(spacing: 18) {
            LibraryEntryCard(action: onOpenLibrary)

            LazyVGrid(columns: columns, spacing: 16) {
                ForEach(AdventureCatalog.all) { adventure in
                    adventureCard(adventure)
                }
            }
        }
    }

    private func adventureCard(_ adventure: AdventureDefinition) -> some View {
        AdventurePathCard(
            adventure: adventure,
            isPlayable: progress.isAdventurePlayable(adventure),
            progressLabel: progressLabel(for: adventure),
            statusText: statusText(for: adventure)
        ) {
            onOpenAdventure(adventure)
        }
    }

    private var header: some View {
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
                Text(L10n.tr("adventures.title"))
                    .font(.system(size: 30, weight: .black, design: .rounded))
                    .foregroundStyle(.white)
                Text(L10n.tr("adventures.subtitle"))
                    .font(.system(size: 14, weight: .medium, design: .rounded))
                    .foregroundStyle(.white.opacity(0.7))
            }

            Spacer()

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

private struct LibraryEntryCard: View {
    let action: () -> Void
    private let corner: CGFloat = 24

    var body: some View {
        Button(action: action) {
            HStack(spacing: 16) {
                Image("LibraryBookPrimordial")
                    .resizable()
                    .scaledToFit()
                    .frame(width: 58, height: 78)
                    .shadow(color: Color.orange.opacity(0.35), radius: 8, y: 4)

                VStack(alignment: .leading, spacing: 6) {
                    Text(L10n.tr("library.title"))
                        .font(.system(size: 20, weight: .heavy, design: .rounded))
                        .foregroundStyle(.white)
                        .shadow(color: .black.opacity(0.45), radius: 4, y: 1)

                    Text(L10n.tr("library.entry.subtitle"))
                        .font(.system(size: 13, weight: .semibold, design: .rounded))
                        .foregroundStyle(.white.opacity(0.78))
                        .shadow(color: .black.opacity(0.35), radius: 3, y: 1)
                        .lineLimit(3)
                        .fixedSize(horizontal: false, vertical: true)
                }

                Spacer(minLength: 0)

                Image(systemName: "chevron.right")
                    .font(.system(size: 14, weight: .bold))
                    .foregroundStyle(.white.opacity(0.5))
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 15)
            .background {
                RoundedRectangle(cornerRadius: corner, style: .continuous)
                    .fill(.black.opacity(0.38))
                    .overlay {
                        RoundedRectangle(cornerRadius: corner, style: .continuous)
                            .strokeBorder(
                                LinearGradient(
                                    colors: [
                                        Color(red: 1.0, green: 0.86, blue: 0.45).opacity(0.4),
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
        .accessibilityHint(L10n.tr("library.a11y.open_shelf"))
    }
}

private struct AdventurePathCard: View {
    let adventure: AdventureDefinition
    let isPlayable: Bool
    let progressLabel: String?
    let statusText: String
    let action: () -> Void

    private let corner: CGFloat = 24
    private var cardShape: RoundedRectangle {
        RoundedRectangle(cornerRadius: corner, style: .continuous)
    }

    var body: some View {
        Button(action: action) {
            HStack(spacing: 16) {
                adventureIcon
                    .frame(width: 84, height: 84)
                    .clipped()

                VStack(alignment: .leading, spacing: 6) {
                    if adventure.shouldSpoilTitle {
                        MysteryAdventureTitle(accent: accentColors.first ?? .orange)
                    } else {
                        Text(adventure.title)
                            .font(.system(size: 20, weight: .heavy, design: .rounded))
                            .foregroundStyle(.white)
                            .shadow(color: .black.opacity(0.45), radius: 4, y: 1)
                            .lineLimit(2)
                            .minimumScaleFactor(0.85)
                    }

                    Text(statusText)
                        .font(.system(size: 13, weight: .semibold, design: .rounded))
                        .foregroundStyle(isPlayable ? .white.opacity(0.78) : .orange.opacity(0.95))
                        .shadow(color: .black.opacity(0.35), radius: 3, y: 1)
                        .lineLimit(3)
                        .fixedSize(horizontal: false, vertical: true)

                    if let progressLabel {
                        HStack(spacing: 4) {
                            Image(systemName: "star.fill")
                                .font(.system(size: 11, weight: .bold))
                                .foregroundStyle(.yellow)
                            Text(progressLabel)
                                .font(.system(size: 12, weight: .bold, design: .rounded))
                                .foregroundStyle(.white.opacity(0.88))
                        }
                        .padding(.horizontal, 9)
                        .padding(.vertical, 4)
                        .background(.black.opacity(0.35), in: Capsule())
                    }
                }

                Spacer(minLength: 0)

                Image(systemName: isPlayable ? "chevron.right" : "lock.fill")
                    .font(.system(size: 14, weight: .bold))
                    .foregroundStyle(.white.opacity(0.5))
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 15)
            .background { cardBackdrop }
            .clipShape(cardShape)
            .contentShape(cardShape)
            .overlay {
                cardShape.strokeBorder(borderGradient, lineWidth: 1)
            }
            .shadow(color: .black.opacity(0.28), radius: 10, y: 5)
        }
        .buttonStyle(PressedButtonStyle())
        // Keeps this card's hit region from competing with neighbors.
        .contentShape(cardShape)
        .opacity(isPlayable ? 1 : 0.88)
    }

    @ViewBuilder
    private var cardBackdrop: some View {
        ZStack {
            if let backdrop = adventure.tileBackdrop {
                Image(backdrop)
                    .resizable()
                    .scaledToFill()
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .clipped()
                    .overlay {
                        LinearGradient(
                            colors: [
                                Color.black.opacity(isPlayable ? 0.42 : 0.58),
                                Color.black.opacity(isPlayable ? 0.28 : 0.48),
                                Color.black.opacity(isPlayable ? 0.5 : 0.62)
                            ],
                            startPoint: .leading,
                            endPoint: .trailing
                        )
                    }
                    .overlay(alignment: .topLeading) {
                        // Soft accent wash — fine, not loud.
                        LinearGradient(
                            colors: [
                                accentColors.first?.opacity(isPlayable ? 0.22 : 0.1) ?? .clear,
                                .clear
                            ],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    }
            } else {
                cardShape
                    .fill(.black.opacity(isPlayable ? 0.38 : 0.28))
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .clipped()
        .allowsHitTesting(false)
    }

    private var borderGradient: LinearGradient {
        LinearGradient(
            colors: [
                Color.white.opacity(isPlayable ? 0.28 : 0.1),
                (accentColors.last ?? .orange).opacity(isPlayable ? 0.35 : 0.08),
                Color.white.opacity(isPlayable ? 0.12 : 0.05)
            ],
            startPoint: .topLeading,
            endPoint: .bottomTrailing
        )
    }

    @ViewBuilder
    private var adventureIcon: some View {
        ZStack {
            Circle()
                .fill(.black.opacity(0.25))
                .overlay {
                    Circle()
                        .strokeBorder(
                            LinearGradient(
                                colors: [
                                    Color.white.opacity(0.45),
                                    (accentColors.first ?? .white).opacity(0.35)
                                ],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            ),
                            lineWidth: 1.5
                        )
                }
                .shadow(color: .black.opacity(0.35), radius: 6, y: 3)

            switch adventure.icon {
            case .asset(let name):
                Image(name)
                    .resizable()
                    .scaledToFill()
                    .frame(width: 84, height: 84)
                    .clipShape(Circle())
            case .system(let name):
                Image(systemName: name)
                    .font(.system(size: 30, weight: .bold))
                    .foregroundStyle(.white.opacity(isPlayable ? 1 : 0.7))
                    .frame(width: 84, height: 84)
                    .background(
                        LinearGradient(
                            colors: accentColors.map { $0.opacity(isPlayable ? 0.85 : 0.4) },
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        ),
                        in: Circle()
                    )
            }
        }
        .saturation(isPlayable ? 1 : 0.55)
        .brightness(isPlayable ? 0 : -0.08)
    }

    private var accentColors: [Color] {
        adventure.accentColors.map(Self.color(named:))
    }

    private static func color(named name: String) -> Color {
        switch name {
        case "pink": return .pink
        case "orange": return .orange
        case "indigo": return .indigo
        case "cyan": return .cyan
        case "red": return .red
        case "green": return .green
        case "mint": return .mint
        default: return .purple
        }
    }
}

/// Soft sealed-name glyphs — hints a story without revealing its title.
private struct MysteryAdventureTitle: View {
    var accent: Color

    @State private var shimmer = false

    private let barWidths: [CGFloat] = [11, 17, 9, 15, 12, 18, 10]

    var body: some View {
        VStack(alignment: .leading, spacing: 7) {
            HStack(spacing: 7) {
                Image(systemName: "sparkle")
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(
                        LinearGradient(
                            colors: [accent.opacity(0.95), Color.white.opacity(0.7)],
                            startPoint: .top,
                            endPoint: .bottom
                        )
                    )
                    .symbolEffect(.pulse, options: .repeating.speed(0.55))

                ZStack(alignment: .leading) {
                    HStack(spacing: 4) {
                        ForEach(Array(barWidths.enumerated()), id: \.offset) { _, width in
                            Capsule()
                                .fill(
                                    LinearGradient(
                                        colors: [
                                            Color.white.opacity(0.34),
                                            Color.white.opacity(0.14)
                                        ],
                                        startPoint: .top,
                                        endPoint: .bottom
                                    )
                                )
                                .frame(width: width, height: 10)
                        }
                    }

                    // Gentle light sweep across the sealed name.
                    Capsule()
                        .fill(
                            LinearGradient(
                                colors: [
                                    .clear,
                                    Color.white.opacity(0.45),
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
                .font(.system(size: 12, weight: .semibold, design: .rounded))
                .foregroundStyle(.white.opacity(0.52))
                .tracking(0.6)
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(L10n.tr("adventure.coming.badge"))
        .onAppear {
            withAnimation(.easeInOut(duration: 2.4).repeatForever(autoreverses: false)) {
                shimmer = true
            }
        }
    }
}
