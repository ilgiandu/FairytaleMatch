import SwiftUI

struct ChapterMapView: View {
    @Bindable var progress: LevelProgressStore
    var adventureTitle: String = L10n.tr("adventure.primordial.title")
    var adventureID: String = AdventureID.primordial
    var isAdventureAvailable: Bool = true
    let onBack: () -> Void
    let onOpenChapter: (ChapterDefinition) -> Void

    private let nodeStep: CGFloat = 168

    var body: some View {
        VStack(spacing: 0) {
            header
                .padding(.horizontal, 20)
                .padding(.top, 8)
                .padding(.bottom, 10)

            if isAdventureAvailable {
                ScrollViewReader { proxy in
                    ScrollView {
                        pathContent
                            .padding(.horizontal, 12)
                            .padding(.bottom, 40)
                            .padding(.top, 10)
                    }
                    .onAppear {
                        scrollToFocus(proxy: proxy)
                    }
                }
            } else if let adventure = AdventureCatalog.adventure(id: adventureID), adventure.isFutureStub {
                comingSoonPanel
                    .padding(.horizontal, 20)
            } else {
                lockedAdventurePanel
                    .padding(.horizontal, 20)
            }
        }
    }

    private var header: some View {
        HStack(alignment: .center, spacing: 12) {
            MapGlassHeaderButton(systemImage: "chevron.left", action: onBack)
                .accessibilityLabel(L10n.tr("a11y.back_map"))

            VStack(alignment: .leading, spacing: 2) {
                Text(adventureTitle)
                    .font(.system(size: 26, weight: .black, design: .serif))
                    .foregroundStyle(.white)
                    .shadow(color: .black.opacity(0.5), radius: 6, y: 2)
                    .lineLimit(2)
                    .minimumScaleFactor(0.85)
            }

            Spacer(minLength: 8)

            VStack(alignment: .trailing, spacing: 6) {
                LivesBadge(progress: progress, compact: true)
                if isAdventureAvailable {
                    HStack(spacing: 5) {
                        StorybookIcon(name: StorybookIconAsset.stars, size: StorybookIconMetrics.stars)
                        Text("\(progress.totalStars)/\(progress.maxStars)")
                            .font(.system(size: 13, weight: .bold, design: .serif))
                            .foregroundStyle(.white)
                            .monospacedDigit()
                    }
                    .padding(.horizontal, 10)
                    .padding(.vertical, 6)
                    .background(.black.opacity(0.4), in: Capsule())
                    .overlay { Capsule().stroke(.white.opacity(0.12), lineWidth: 1) }
                }
            }
        }
    }

    private var pathContent: some View {
        let chapters = LevelCatalog.chapters(for: adventureID)
        return GeometryReader { geo in
            // Full zigzag; plaques sit beside emblems on the open (inward) side.
            let amplitude = min(104, geo.size.width * 0.28)
            let points = Self.trailPoints(
                count: chapters.count,
                width: geo.size.width,
                amplitude: amplitude,
                step: nodeStep
            )

            ZStack(alignment: .top) {
                MapTrailStroke(points: points, lineWidth: 12, style: .forAdventure(adventureID))
                MapTrailBeads(points: points, size: 22, adventureID: adventureID)

                // Top = last chapter, bottom = chapter 1 (climb upward).
                VStack(spacing: 0) {
                    ForEach(Array(chapters.enumerated().reversed()), id: \.element.id) { index, chapter in
                        let bias = PathMapGeometry.xOffset(index: index, amplitude: amplitude)
                        // Title tile centered between this emblem and the next (last → previous).
                        let anchorIndex = index < chapters.count - 1 ? index + 1 : max(0, index - 1)
                        let anchorBias = PathMapGeometry.xOffset(index: anchorIndex, amplitude: amplitude)
                        ChapterPathNode(
                            chapter: chapter,
                            isUnlocked: progress.isChapterUnlocked(chapter.id, adventureID: adventureID),
                            isCleared: progress.isChapterCleared(chapter.id, adventureID: adventureID),
                            stars: progress.stars(forChapter: chapter.id),
                            maxStars: progress.maxStars(forChapter: chapter.id),
                            isCurrent: isCurrentChapter(index: index, chapters: chapters),
                            pathBias: bias,
                            anchorBias: anchorBias
                        ) {
                            guard progress.isChapterUnlocked(chapter.id, adventureID: adventureID) else { return }
                            onOpenChapter(chapter)
                        }
                        .frame(maxWidth: .infinity)
                        .frame(height: nodeStep)
                        .id(Self.nodeID(chapter.id))
                    }
                }
                .frame(maxWidth: .infinity)
            }
        }
        .frame(height: CGFloat(LevelCatalog.chapters(for: adventureID).count) * nodeStep)
    }

    private func isCurrentChapter(index: Int, chapters: [ChapterDefinition]) -> Bool {
        let chapter = chapters[index]
        guard progress.isChapterUnlocked(chapter.id, adventureID: adventureID),
              !progress.isChapterCleared(chapter.id, adventureID: adventureID) else { return false }
        if index == 0 { return true }
        return progress.isChapterCleared(chapters[index - 1].id, adventureID: adventureID)
    }

    private func scrollToFocus(proxy: ScrollViewProxy) {
        let chapters = LevelCatalog.chapters(for: adventureID)
        let focusID = chapters.enumerated().first { index, chapter in
            isCurrentChapter(index: index, chapters: chapters)
        }?.element.id ?? chapters.first?.id
        guard let focusID else { return }
        DispatchQueue.main.async {
            proxy.scrollTo(Self.nodeID(focusID), anchor: .center)
        }
    }

    static func nodeID(_ chapterID: Int) -> String { "chapter-node-\(chapterID)" }

    /// Index 0 (start) at the bottom; higher indices climb toward the top.
    static func trailPoints(count: Int, width: CGFloat, amplitude: CGFloat, step: CGFloat) -> [CGPoint] {
        let midX = width / 2
        return (0..<count).map { i in
            CGPoint(
                x: midX + PathMapGeometry.xOffset(index: i, amplitude: amplitude),
                y: step / 2 + CGFloat(count - 1 - i) * step
            )
        }
    }

    private var comingSoonPanel: some View {
        lockPanel(
            title: L10n.tr("adventure.coming.badge"),
            subtitle: L10n.tr("adventure.coming.subtitle")
        )
    }

    private var lockedAdventurePanel: some View {
        let adventure = AdventureCatalog.adventure(id: adventureID)
        let required = adventure?.unlockAfterPrimordialLevel ?? 0
        let subtitle: String
        if adventureID == AdventureID.shadowSea {
            subtitle = L10n.tr("adventure.shadow.coming")
        } else if required > 0 {
            subtitle = L10n.trf("adventure.locked.unlock_level", required)
        } else {
            subtitle = L10n.tr("adventure.locked.badge")
        }
        return lockPanel(
            title: L10n.tr("adventure.locked.badge"),
            subtitle: subtitle
        )
    }

    private func lockPanel(title: String, subtitle: String) -> some View {
        VStack(spacing: 14) {
            Image(systemName: "lock.fill")
                .font(.system(size: 28, weight: .bold))
                .foregroundStyle(.orange.opacity(0.9))
                .frame(width: 64, height: 64)
                .background(.black.opacity(0.35), in: Circle())

            Text(title)
                .font(.system(size: 22, weight: .black, design: .serif))
                .foregroundStyle(.white)

            Text(subtitle)
                .font(.system(size: 14, weight: .medium, design: .serif))
                .foregroundStyle(.white.opacity(0.65))
                .multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 48)
        .padding(.horizontal, 20)
        .background(.black.opacity(0.28), in: RoundedRectangle(cornerRadius: 22, style: .continuous))
        .padding(.top, 8)
    }
}

private struct ChapterPathNode: View {
    let chapter: ChapterDefinition
    let isUnlocked: Bool
    let isCleared: Bool
    let stars: Int
    let maxStars: Int
    let isCurrent: Bool
    var pathBias: CGFloat = 0
    /// Horizontal offset of the partner emblem (next chapter, or previous for the last).
    var anchorBias: CGFloat = 0
    let action: () -> Void

    @State private var pulse = false

    private let emblemRadius: CGFloat = 50
    private let sideGap: CGFloat = 10

    var body: some View {
        Button(action: action) {
            GeometryReader { geo in
                let mid = geo.size.width / 2
                let emblemX = mid + pathBias
                // Tile sits on the partner emblem’s vertical line (ch1 → ch2, …; ch5 → ch4).
                let plaqueX = mid + anchorBias
                let maxHalf = abs(anchorBias - pathBias) - emblemRadius - sideGap
                let widthPlaque = min(156, max(108, maxHalf * 2))

                ZStack {
                    emblem
                        .position(x: emblemX, y: geo.size.height * 0.48)

                    labelColumn
                        .frame(width: widthPlaque)
                        .position(x: plaqueX, y: geo.size.height * 0.48)
                }
                .frame(width: geo.size.width, height: geo.size.height)
            }
            .frame(maxWidth: .infinity)
            .frame(height: rowHeight)
        }
        .buttonStyle(.plain)
        .disabled(!isUnlocked)
        .opacity(isUnlocked ? 1 : 0.72)
        .onAppear {
            guard isCurrent else { return }
            withAnimation(.easeInOut(duration: 1.15).repeatForever(autoreverses: true)) {
                pulse = true
            }
        }
    }

    private var rowHeight: CGFloat { 168 }

    private var labelColumn: some View {
        VStack(spacing: 6) {
            MapTitlePlaque(
                title: chapter.title,
                subtitle: chapter.subtitle,
                textAlignment: .center
            )

            if isUnlocked {
                HStack(spacing: 4) {
                    StorybookIcon(name: StorybookIconAsset.stars, size: StorybookIconMetrics.stars)
                    Text("\(stars)/\(maxStars)")
                        .font(.system(size: 12, weight: .bold, design: .serif))
                        .foregroundStyle(.white.opacity(0.9))
                        .monospacedDigit()
                }
                .padding(.horizontal, 10)
                .padding(.vertical, 3)
                .background(.black.opacity(0.4), in: Capsule())
            }
        }
    }

    private var emblem: some View {
        ZStack {
            if isCurrent {
                Circle()
                    .stroke(MapTrailStyle.forAdventure(chapter.adventureId).accent.opacity(0.55), lineWidth: 3)
                    .frame(width: 112, height: 112)
                    .scaleEffect(pulse ? 1.12 : 0.96)
                    .opacity(pulse ? 0.25 : 0.75)
            }

            Image(MapArt.chapterEmblem(chapterID: chapter.id, adventureID: chapter.adventureId))
                .resizable()
                .scaledToFit()
                .frame(width: 100, height: 100)
                .clipShape(Circle())
                .overlay {
                    Circle()
                        .stroke(
                            LinearGradient(
                                colors: rimColors,
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            ),
                            lineWidth: isCurrent ? 3 : 1.5
                        )
                }
                .shadow(
                    color: isUnlocked
                        ? MapTrailStyle.forAdventure(chapter.adventureId).accent.opacity(isCurrent ? 0.55 : 0.28)
                        : .clear,
                    radius: isCurrent ? 16 : 10,
                    y: 5
                )
                .saturation(isUnlocked ? 1 : 0.15)
                .brightness(isUnlocked ? 0 : -0.18)

            if !isUnlocked {
                Image(systemName: "lock.fill")
                    .font(.system(size: 24, weight: .bold))
                    .foregroundStyle(.white.opacity(0.85))
                    .shadow(color: .black.opacity(0.6), radius: 4, y: 2)
            }

            if isCleared {
                Image(systemName: "checkmark.seal.fill")
                    .font(.system(size: 20, weight: .bold))
                    .foregroundStyle(
                        LinearGradient(
                            colors: [.green, Color(red: 0.35, green: 0.9, blue: 0.55)],
                            startPoint: .top,
                            endPoint: .bottom
                        )
                    )
                    .background(Circle().fill(.black.opacity(0.35)).frame(width: 24, height: 24))
                    .offset(x: 34, y: -34)
            }

            Text("\(chapter.id)")
                .font(.system(size: 12, weight: .black, design: .serif))
                .foregroundStyle(.white)
                .monospacedDigit()
                .padding(.horizontal, 7)
                .padding(.vertical, 2)
                .background(
                    Capsule()
                        .fill(.black.opacity(0.55))
                        .overlay { Capsule().stroke(.white.opacity(0.2), lineWidth: 1) }
                )
                .offset(y: 38)
        }
        .frame(height: 108)
    }

    private var rimColors: [Color] {
        let accent = MapTrailStyle.forAdventure(chapter.adventureId).accent
        if isCurrent {
            return [Color.white.opacity(0.9), accent.opacity(0.7)]
        }
        if isCleared {
            return [Color.green.opacity(0.75), Color.white.opacity(0.35)]
        }
        if isUnlocked {
            return [Color.white.opacity(0.4), accent.opacity(0.35)]
        }
        return [Color.white.opacity(0.12), Color.white.opacity(0.05)]
    }
}
