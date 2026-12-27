import SwiftUI

struct LevelMapView: View {
    @Bindable var progress: LevelProgressStore
    let chapter: ChapterDefinition
    var onBack: () -> Void
    var onShowStory: (() -> Void)? = nil
    var onNoLives: (() -> Void)? = nil
    let onPlay: (LevelDefinition) -> Void

    private let nodeStep: CGFloat = 112

    var body: some View {
        VStack(spacing: 0) {
            header
                .padding(.horizontal, 20)
                .padding(.top, 8)
                .padding(.bottom, 8)

            ScrollViewReader { proxy in
                ScrollView {
                    pathContent
                        .padding(.horizontal, 12)
                        .padding(.bottom, 40)
                        .padding(.top, 8)
                }
                .onAppear {
                    scrollToFocus(proxy: proxy)
                }
            }
        }
    }

    private var header: some View {
        HStack(alignment: .top, spacing: 12) {
            MapGlassHeaderButton(systemImage: "chevron.left", action: onBack)
                .accessibilityLabel(L10n.tr("a11y.back_chapters"))

            VStack(alignment: .leading, spacing: 6) {
                Text(chapter.title)
                    .font(.system(size: 24, weight: .black, design: .serif))
                    .foregroundStyle(.white)
                    .shadow(color: .black.opacity(0.5), radius: 6, y: 2)
                    .lineLimit(2)

                HStack(spacing: 8) {
                    Text(L10n.trf("level.cap_label", chapter.id))
                        .font(.system(size: 12, weight: .semibold, design: .serif))
                        .foregroundStyle(.white.opacity(0.75))
                        .monospacedDigit()

                    HStack(spacing: 4) {
                        StorybookIcon(name: StorybookIconAsset.stars, size: StorybookIconMetrics.stars)
                        Text("\(progress.stars(forChapter: chapter.id))/\(progress.maxStars(forChapter: chapter.id))")
                            .font(.system(size: 12, weight: .bold, design: .serif))
                            .foregroundStyle(.white)
                            .monospacedDigit()
                    }
                    .padding(.horizontal, 8)
                    .padding(.vertical, 4)
                    .background(.black.opacity(0.4), in: Capsule())
                }
            }

            Spacer(minLength: 8)

            VStack(spacing: 8) {
                LivesBadge(progress: progress, compact: true)
                if let onShowStory {
                    MapGlassHeaderButton(systemImage: "book.fill", action: onShowStory)
                        .accessibilityLabel(L10n.tr("a11y.reread_story"))
                }
            }
        }
    }

    private var pathContent: some View {
        let levels = chapter.levels
        return GeometryReader { geo in
            let amplitude = min(104, geo.size.width * 0.28)
            let points = ChapterMapView.trailPoints(
                count: levels.count,
                width: geo.size.width,
                amplitude: amplitude,
                step: nodeStep
            )

            ZStack(alignment: .top) {
                MapTrailStroke(points: points, lineWidth: 9, style: .forAdventure(chapter.adventureId))
                MapTrailBeads(points: points, size: 16, adventureID: chapter.adventureId)

                // Top = last level, bottom = level 1 (climb upward).
                VStack(spacing: 0) {
                    ForEach(Array(levels.enumerated().reversed()), id: \.element.id) { index, level in
                        let isCurrent = isCurrentLevel(index: index, levels: levels)
                        LevelPathNode(
                            level: level,
                            isUnlocked: progress.isUnlocked(level.id, adventureID: chapter.adventureId),
                            isCleared: progress.isCleared(level.id, adventureID: chapter.adventureId),
                            stars: progress.stars(for: level.id),
                            isCurrent: isCurrent
                        ) {
                            guard progress.isUnlocked(level.id, adventureID: chapter.adventureId) else { return }
                            progress.refreshLives()
                            if progress.canPlay {
                                onPlay(level)
                            } else {
                                onNoLives?()
                            }
                        }
                        .offset(x: PathMapGeometry.xOffset(index: index, amplitude: amplitude))
                        .frame(height: nodeStep)
                        .id(Self.nodeID(level.id))
                    }
                }
                .frame(maxWidth: .infinity)
            }
        }
        .frame(height: CGFloat(chapter.levels.count) * nodeStep)
    }

    private func isCurrentLevel(index: Int, levels: [LevelDefinition]) -> Bool {
        let level = levels[index]
        guard progress.isUnlocked(level.id, adventureID: chapter.adventureId),
              !progress.isCleared(level.id, adventureID: chapter.adventureId) else { return false }
        if index == 0 { return true }
        return progress.isCleared(levels[index - 1].id, adventureID: chapter.adventureId)
    }

    private func scrollToFocus(proxy: ScrollViewProxy) {
        let levels = chapter.levels
        let focusID = levels.enumerated().first { index, level in
            isCurrentLevel(index: index, levels: levels)
        }?.element.id ?? levels.first?.id
        guard let focusID else { return }
        DispatchQueue.main.async {
            proxy.scrollTo(Self.nodeID(focusID), anchor: .center)
        }
    }

    private static func nodeID(_ levelID: Int) -> String { "level-node-\(levelID)" }
}

private struct LevelPathNode: View {
    let level: LevelDefinition
    let isUnlocked: Bool
    let isCleared: Bool
    let stars: Int
    let isCurrent: Bool
    let action: () -> Void

    @State private var pulse = false

    var body: some View {
        Button(action: action) {
            VStack(spacing: 6) {
                ZStack {
                    if isCurrent {
                        Circle()
                            .fill(
                                RadialGradient(
                                    colors: [
                                        MapTrailStyle.forAdventure(level.adventureId).accent.opacity(0.45),
                                        .clear
                                    ],
                                    center: .center,
                                    startRadius: 8,
                                    endRadius: 48
                                )
                            )
                            .frame(width: 96, height: 96)
                            .scaleEffect(pulse ? 1.08 : 0.92)
                            .opacity(pulse ? 0.55 : 0.9)
                    }

                    Image(MapArt.levelPlate(adventureID: level.adventureId))
                        .resizable()
                        .scaledToFit()
                        .frame(width: 78, height: 78)
                        .clipShape(Circle())
                        .overlay {
                            Circle()
                                .stroke(rimColor, lineWidth: isCurrent ? 3 : 1.5)
                        }
                        .shadow(
                            color: isUnlocked
                                ? MapTrailStyle.forAdventure(level.adventureId).accent.opacity(isCurrent ? 0.5 : 0.25)
                                : .clear,
                            radius: isCurrent ? 14 : 8,
                            y: 4
                        )
                        .saturation(plateSaturation)
                        .brightness(isUnlocked ? 0 : -0.22)
                        .colorMultiply(clearedTint)

                    if isUnlocked {
                        Text("\(level.indexInChapter)")
                            .font(.system(size: 24, weight: .black, design: .serif))
                            .foregroundStyle(.white)
                            .monospacedDigit()
                            .shadow(color: .black.opacity(0.65), radius: 2, y: 1)
                    } else {
                        Image(systemName: "lock.fill")
                            .font(.system(size: 18, weight: .bold))
                            .foregroundStyle(.white.opacity(0.7))
                            .shadow(color: .black.opacity(0.5), radius: 2, y: 1)
                    }
                }
                .frame(height: 84)

                if isUnlocked {
                    StarsView(filled: stars, size: 11, spacing: 2)
                }
            }
        }
        .disabled(!isUnlocked)
        .buttonStyle(.plain)
        .opacity(isUnlocked ? 1 : 0.62)
        .accessibilityLabel(level.displayTitle)
        .onAppear {
            guard isCurrent else { return }
            withAnimation(.easeInOut(duration: 1.05).repeatForever(autoreverses: true)) {
                pulse = true
            }
        }
    }

    private var rimColor: Color {
        if isCurrent { return .white.opacity(0.9) }
        if isCleared { return Color.green.opacity(0.65) }
        if isUnlocked { return Color.white.opacity(0.28) }
        return Color.white.opacity(0.1)
    }

    private var plateSaturation: Double {
        if !isUnlocked { return 0.2 }
        if isCleared { return 0.95 }
        return 1
    }

    private var clearedTint: Color {
        isCleared ? Color(red: 0.82, green: 1.0, blue: 0.88) : .white
    }
}

