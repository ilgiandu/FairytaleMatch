import SwiftUI

struct ChapterMapView: View {
    @Bindable var progress: LevelProgressStore
    var adventureTitle: String = L10n.tr("adventure.primordial.title")
    var adventureID: String = AdventureID.primordial
    var isAdventureAvailable: Bool = true
    let onBack: () -> Void
    let onOpenChapter: (ChapterDefinition) -> Void

    var body: some View {
        GeometryReader { geo in
            let canvas = DuoCanvas.resolve(in: geo)
            let screen = ChapterLayout.metrics(for: canvas.size)
            let metrics = canvas.fold == nil ? screen : ChapterLayout.fitted(screen, to: canvas.size)

            poseBody(metrics: metrics)
                .frame(width: geo.size.width, height: geo.size.height)
        }
    }

    private func poseBody(metrics: ChapterPoseMetrics) -> some View {
        VStack(spacing: 0) {
            header(metrics: metrics)
                .padding(.leading, metrics.headerPaddingLeading)
                .padding(.trailing, metrics.headerPaddingTrailing)
                .padding(.top, 8)
                .padding(.bottom, 10)

            if isAdventureAvailable {
                ScrollViewReader { proxy in
                    ScrollView {
                        pathContent(metrics: metrics)
                            .padding(.leading, metrics.pathPaddingLeading)
                            .padding(.trailing, metrics.pathPaddingTrailing)
                            .padding(.bottom, 40)
                            .padding(.top, 10)
                    }
                    .onAppear {
                        scrollToFocus(proxy: proxy)
                    }
                }
            } else if let adventure = AdventureCatalog.adventure(id: adventureID), adventure.isFutureStub {
                comingSoonPanel(metrics: metrics)
                    .padding(.leading, metrics.headerPaddingLeading)
                    .padding(.trailing, metrics.headerPaddingTrailing)
            } else {
                lockedAdventurePanel(metrics: metrics)
                    .padding(.leading, metrics.headerPaddingLeading)
                    .padding(.trailing, metrics.headerPaddingTrailing)
            }
        }
    }

    private func header(metrics: ChapterPoseMetrics) -> some View {
        HStack(alignment: .center, spacing: 12) {
            Button(action: onBack) {
                ChapterChevronIcon(size: metrics.chevron)
                    .frame(width: 44, height: 44)
                    .background(ChapterChrome.night, in: Circle())
                    .overlay {
                        Circle().strokeBorder(ChapterChrome.gold, lineWidth: ChapterChrome.frameWidth)
                    }
            }
            .buttonStyle(PressedButtonStyle())
            .accessibilityLabel(L10n.tr("a11y.back_map"))

            VStack(alignment: .leading, spacing: 2) {
                Text(adventureTitle)
                    .font(.system(size: metrics.headerTitleSize, weight: .black, design: .serif))
                    .foregroundStyle(ChapterChrome.ivory)
                    .shadow(color: .black.opacity(0.72), radius: 5, y: 1)
                    .shadow(color: .black.opacity(0.45), radius: 10, y: 2)
                    .fixedSize(horizontal: false, vertical: true)
            }

            Spacer(minLength: 8)

            VStack(alignment: .trailing, spacing: 6) {
                LivesBadge(progress: progress, compact: true)
                if isAdventureAvailable {
                    ChapterStarsPill(
                        text: "\(progress.totalStars)/\(progress.maxStars)",
                        iconSize: metrics.starsHeader,
                        fontSize: 13
                    )
                }
            }
        }
    }

    private func pathContent(metrics: ChapterPoseMetrics) -> some View {
        let chapters = LevelCatalog.chapters(for: adventureID)
        return GeometryReader { geo in
            // Full zigzag; plaques sit beside emblems on the open (inward) side.
            let amplitude = ChapterLayout.amplitude(forPathWidth: geo.size.width)
            let points = Self.trailPoints(
                count: chapters.count,
                width: geo.size.width,
                amplitude: amplitude,
                step: metrics.nodeStep
            )

            ZStack(alignment: .top) {
                ChapterGoldTrail(points: points, lineWidth: metrics.trailLineWidth)
                MapTrailBeads(points: points, size: ChapterLayout.trailBeads, adventureID: adventureID)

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
                            anchorBias: anchorBias,
                            metrics: metrics
                        ) {
                            guard progress.isChapterUnlocked(chapter.id, adventureID: adventureID) else { return }
                            onOpenChapter(chapter)
                        }
                        .frame(maxWidth: .infinity)
                        .frame(height: metrics.nodeStep)
                        .id(Self.nodeID(chapter.id))
                    }
                }
                .frame(maxWidth: .infinity)
            }
        }
        .frame(height: CGFloat(LevelCatalog.chapters(for: adventureID).count) * metrics.nodeStep)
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

    private func comingSoonPanel(metrics: ChapterPoseMetrics) -> some View {
        lockPanel(
            title: L10n.tr("adventure.coming.badge"),
            subtitle: L10n.tr("adventure.coming.subtitle"),
            metrics: metrics
        )
    }

    private func lockedAdventurePanel(metrics: ChapterPoseMetrics) -> some View {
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
            subtitle: subtitle,
            metrics: metrics
        )
    }

    private func lockPanel(title: String, subtitle: String, metrics: ChapterPoseMetrics) -> some View {
        VStack(spacing: 14) {
            StorybookIcon(name: ChapterIconAsset.lock, size: metrics.bannerLock)
                .frame(width: 64, height: 64)
                .background(ChapterChrome.nightDeep, in: Circle())
                .overlay {
                    Circle().strokeBorder(ChapterChrome.gold, lineWidth: ChapterChrome.frameWidth)
                }

            Text(title)
                .font(.system(size: 22, weight: .black, design: .serif))
                .foregroundStyle(ChapterChrome.ivory)
                .shadow(color: .black.opacity(0.45), radius: 3, y: 1)
                .fixedSize(horizontal: false, vertical: true)

            Text(subtitle)
                .font(.system(size: 14, weight: .medium, design: .serif))
                .foregroundStyle(ChapterChrome.ivory)
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 48)
        .padding(.horizontal, 20)
        .background {
            ChapterGoldCardBackground(corner: ChapterChrome.bannerCorner)
        }
        .clipShape(RoundedRectangle(cornerRadius: ChapterChrome.bannerCorner, style: .continuous))
        .overlay {
            ChapterGoldFrame(corner: ChapterChrome.bannerCorner)
        }
        .padding(.top, 8)
    }
}

/// Same quadratic zigzag as the previous trail, drawn as a discreet gold path.
private struct ChapterGoldTrail: View {
    let points: [CGPoint]
    var lineWidth: CGFloat

    var body: some View {
        trailPath
            .stroke(
                ChapterChrome.gold.opacity(0.78),
                style: StrokeStyle(lineWidth: lineWidth, lineCap: .round, lineJoin: .round)
            )
            .shadow(color: ChapterChrome.gold.opacity(0.28), radius: 3, y: 1)
    }

    private var trailPath: Path {
        Path { path in
            guard points.count > 1 else { return }
            path.move(to: points[0])
            for i in 0..<(points.count - 1) {
                let a = points[i]
                let b = points[i + 1]
                let control = CGPoint(x: (a.x + b.x) / 2, y: (a.y + b.y) / 2)
                path.addQuadCurve(to: b, control: control)
            }
        }
    }
}

private struct ChapterChevronIcon: View {
    var size: CGFloat

    var body: some View {
        StorybookIcon(name: StorybookIconAsset.chevron, size: size)
            .accessibilityHidden(true)
    }
}

/// Crops IconSealCheck to its painted seal so the mark reads at about 30pt on the medallion.
private struct ChapterSealCheck: View {
    var visibleSide: CGFloat

    var body: some View {
        let drawn = visibleSide / ChapterLayout.sealArtworkFill
        Image(StorybookIconAsset.sealCheck)
            .renderingMode(.original)
            .resizable()
            .interpolation(.high)
            .scaledToFit()
            .frame(width: drawn, height: drawn)
            .frame(width: visibleSide, height: visibleSide)
            .clipped()
            .accessibilityHidden(true)
    }
}

private struct ChapterStarsPill: View {
    var text: String
    var iconSize: CGFloat
    var fontSize: CGFloat

    var body: some View {
        HStack(spacing: 5) {
            StorybookIcon(name: StorybookIconAsset.stars, size: iconSize)
            Text(text)
                .font(.system(size: fontSize, weight: .bold, design: .serif))
                .foregroundStyle(ChapterChrome.ivory)
                .monospacedDigit()
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 6)
        .background(ChapterChrome.night, in: Capsule())
        .overlay {
            Capsule().strokeBorder(ChapterChrome.gold, lineWidth: 1.5)
        }
    }
}

private struct ChapterGoldCardBackground: View {
    var corner: CGFloat

    var body: some View {
        RoundedRectangle(cornerRadius: corner, style: .continuous)
            .fill(
                LinearGradient(
                    colors: [ChapterChrome.night, ChapterChrome.nightDeep],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                )
            )
    }
}

private struct ChapterGoldFrame: View {
    var corner: CGFloat

    var body: some View {
        RoundedRectangle(cornerRadius: corner, style: .continuous)
            .strokeBorder(ChapterChrome.gold, lineWidth: ChapterChrome.frameWidth)
            .overlay {
                RoundedRectangle(cornerRadius: corner, style: .continuous)
                    .strokeBorder(ChapterChrome.gold.opacity(0.35), lineWidth: 1)
                    .padding(ChapterChrome.frameWidth)
            }
    }
}

private struct ChapterTitlePlaque: View {
    let title: String
    var subtitle: String? = nil

    var body: some View {
        VStack(alignment: .center, spacing: 4) {
            Text(title)
                .font(.system(size: 15, weight: .heavy, design: .serif))
                .foregroundStyle(ChapterChrome.ivory)
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)

            if let subtitle {
                Text(subtitle)
                    .font(.system(size: 11, weight: .semibold, design: .serif))
                    .foregroundStyle(ChapterChrome.ivory.opacity(0.92))
                    .multilineTextAlignment(.center)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 9)
        .frame(maxWidth: .infinity)
        .background {
            ChapterGoldCardBackground(corner: ChapterChrome.plaqueCorner)
        }
        .clipShape(RoundedRectangle(cornerRadius: ChapterChrome.plaqueCorner, style: .continuous))
        .overlay {
            ChapterGoldFrame(corner: ChapterChrome.plaqueCorner)
        }
        .shadow(color: .black.opacity(0.35), radius: 8, y: 4)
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
    var metrics: ChapterPoseMetrics
    let action: () -> Void

    @State private var pulse = false

    var body: some View {
        Button(action: action) {
            GeometryReader { geo in
                let mid = geo.size.width / 2
                let emblemX = mid + pathBias
                // Tile sits on the partner emblem’s vertical line (ch1 → ch2, …; ch5 → ch4).
                let plaqueX = mid + anchorBias
                let widthPlaque = ChapterLayout.plaqueWidth(pathBias: pathBias, anchorBias: anchorBias)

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
            .frame(height: metrics.nodeStep)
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

    private var labelColumn: some View {
        VStack(spacing: 6) {
            ChapterTitlePlaque(
                title: chapter.title,
                subtitle: chapter.subtitle
            )

            if isUnlocked {
                ChapterStarsPill(
                    text: "\(stars)/\(maxStars)",
                    iconSize: metrics.starsNode,
                    fontSize: 12
                )
            }
        }
    }

    private var emblem: some View {
        ZStack {
            if isCurrent {
                Circle()
                    .stroke(ChapterChrome.gold.opacity(0.55), lineWidth: 3)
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
                        ? ChapterChrome.gold.opacity(isCurrent ? 0.55 : 0.28)
                        : .clear,
                    radius: isCurrent ? 16 : 10,
                    y: 5
                )
                .saturation(isUnlocked ? 1 : 0.15)
                .brightness(isUnlocked ? 0 : -0.18)

            if !isUnlocked {
                StorybookIcon(name: ChapterIconAsset.lock, size: metrics.nodeLock)
                    .shadow(color: .black.opacity(0.6), radius: 4, y: 2)
            }

            if isCleared {
                ChapterSealCheck(visibleSide: metrics.sealVisibleSide)
                    .offset(x: ChapterLayout.sealOffset, y: -ChapterLayout.sealOffset)
            }

            Text("\(chapter.id)")
                .font(.system(size: 12, weight: .black, design: .serif))
                .foregroundStyle(ChapterChrome.ivory)
                .monospacedDigit()
                .padding(.horizontal, 7)
                .padding(.vertical, 2)
                .background(
                    Capsule()
                        .fill(ChapterChrome.night)
                        .overlay { Capsule().strokeBorder(ChapterChrome.gold, lineWidth: 1.5) }
                )
                .offset(y: 38)
        }
        .frame(height: 108)
    }

    private var rimColors: [Color] {
        if isCurrent {
            return [ChapterChrome.ivory.opacity(0.9), ChapterChrome.gold.opacity(0.7)]
        }
        if isCleared {
            return [ChapterChrome.gold.opacity(0.85), ChapterChrome.ivory.opacity(0.35)]
        }
        if isUnlocked {
            return [ChapterChrome.ivory.opacity(0.4), ChapterChrome.gold.opacity(0.35)]
        }
        return [ChapterChrome.ivory.opacity(0.12), ChapterChrome.ivory.opacity(0.05)]
    }
}
