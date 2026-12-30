import SwiftUI

struct LevelMapView: View {
    @Bindable var progress: LevelProgressStore
    let chapter: ChapterDefinition
    var onBack: () -> Void
    var onShowStory: (() -> Void)? = nil
    var onNoLives: (() -> Void)? = nil
    let onPlay: (LevelDefinition) -> Void

    var body: some View {
        GeometryReader { geo in
            let canvas = DuoCanvas.resolve(in: geo)
            let screen = LevelLayout.metrics(for: canvas.size)
            let metrics = canvas.fold == nil ? screen : LevelLayout.fitted(screen, to: canvas.size)

            poseBody(metrics: metrics)
                .frame(width: geo.size.width, height: geo.size.height)
        }
    }

    private func poseBody(metrics: LevelPoseMetrics) -> some View {
        VStack(spacing: 0) {
            header(metrics: metrics)
                .padding(.leading, metrics.headerPaddingLeading)
                .padding(.trailing, metrics.headerPaddingTrailing)
                .padding(.top, 8)
                .padding(.bottom, 8)

            ScrollViewReader { proxy in
                ScrollView {
                    pathContent(metrics: metrics)
                        .padding(.leading, metrics.pathPaddingLeading)
                        .padding(.trailing, metrics.pathPaddingTrailing)
                        .padding(.bottom, 40)
                        .padding(.top, 8)
                }
                .onAppear {
                    scrollToFocus(proxy: proxy)
                }
            }
        }
    }

    private func header(metrics: LevelPoseMetrics) -> some View {
        HStack(alignment: .top, spacing: 12) {
            Button(action: onBack) {
                LevelChevronIcon(size: metrics.chevron)
                    .frame(width: 44, height: 44)
                    .background(LevelChrome.night, in: Circle())
                    .overlay {
                        Circle().strokeBorder(LevelChrome.gold, lineWidth: LevelChrome.frameWidth)
                    }
            }
            .buttonStyle(PressedButtonStyle())
            .accessibilityLabel(L10n.tr("a11y.back_chapters"))

            VStack(alignment: .leading, spacing: 6) {
                Text(chapter.title)
                    .font(.system(size: metrics.headerTitleSize, weight: .black, design: .serif))
                    .foregroundStyle(LevelChrome.ivory)
                    .shadow(color: .black.opacity(0.72), radius: 5, y: 1)
                    .shadow(color: .black.opacity(0.45), radius: 10, y: 2)
                    .lineLimit(2)

                HStack(spacing: 8) {
                    Text(L10n.trf("level.cap_label", chapter.id))
                        .font(.system(size: metrics.capLabelSize, weight: .semibold, design: .serif))
                        .foregroundStyle(LevelChrome.ivory)
                        .monospacedDigit()
                        .shadow(color: .black.opacity(0.72), radius: 4, y: 1)
                        .shadow(color: .black.opacity(0.4), radius: 8, y: 2)

                    LevelStarsPill(
                        text: "\(progress.stars(forChapter: chapter.id))/\(progress.maxStars(forChapter: chapter.id))",
                        iconSize: metrics.starsHeader,
                        fontSize: 12
                    )
                }
            }

            Spacer(minLength: 8)

            VStack(spacing: 8) {
                LivesBadge(progress: progress, compact: true)
                if let onShowStory {
                    Button(action: onShowStory) {
                        StorybookIcon(name: LevelIconAsset.story, size: metrics.storyIcon)
                            .frame(width: 44, height: 44)
                            .background(LevelChrome.night, in: Circle())
                            .overlay {
                                Circle().strokeBorder(LevelChrome.gold, lineWidth: LevelChrome.frameWidth)
                            }
                    }
                    .buttonStyle(PressedButtonStyle())
                    .accessibilityLabel(L10n.tr("a11y.reread_story"))
                }
            }
        }
    }

    private func pathContent(metrics: LevelPoseMetrics) -> some View {
        let levels = chapter.levels
        return GeometryReader { geo in
            let amplitude = LevelLayout.amplitude(forPathWidth: geo.size.width)
            let points = ChapterMapView.trailPoints(
                count: levels.count,
                width: geo.size.width,
                amplitude: amplitude,
                step: metrics.nodeStep
            )

            ZStack(alignment: .top) {
                LevelGoldTrail(points: points, lineWidth: metrics.trailLineWidth)
                MapTrailBeads(points: points, size: metrics.trailBeads, adventureID: chapter.adventureId)

                // Top = last level, bottom = level 1 (climb upward).
                VStack(spacing: 0) {
                    ForEach(Array(levels.enumerated().reversed()), id: \.element.id) { index, level in
                        let isCurrent = isCurrentLevel(index: index, levels: levels)
                        LevelPathNode(
                            level: level,
                            isUnlocked: progress.isUnlocked(level.id, adventureID: chapter.adventureId),
                            isCleared: progress.isCleared(level.id, adventureID: chapter.adventureId),
                            stars: progress.stars(for: level.id),
                            isCurrent: isCurrent,
                            metrics: metrics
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
                        .frame(height: metrics.nodeStep)
                        .id(Self.nodeID(level.id))
                    }
                }
                .frame(maxWidth: .infinity)
            }
        }
        .frame(height: CGFloat(chapter.levels.count) * metrics.nodeStep)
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

/// Same quadratic zigzag as the previous trail, drawn as a discreet gold path.
private struct LevelGoldTrail: View {
    let points: [CGPoint]
    var lineWidth: CGFloat

    var body: some View {
        trailPath
            .stroke(
                LevelChrome.gold.opacity(0.78),
                style: StrokeStyle(lineWidth: lineWidth, lineCap: .round, lineJoin: .round)
            )
            .shadow(color: LevelChrome.gold.opacity(0.28), radius: 3, y: 1)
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

private struct LevelChevronIcon: View {
    var size: CGFloat

    var body: some View {
        StorybookIcon(name: StorybookIconAsset.chevron, size: size)
            .accessibilityHidden(true)
    }
}

private struct LevelStarsPill: View {
    var text: String
    var iconSize: CGFloat
    var fontSize: CGFloat

    var body: some View {
        HStack(spacing: 5) {
            StorybookIcon(name: StorybookIconAsset.stars, size: iconSize)
            Text(text)
                .font(.system(size: fontSize, weight: .bold, design: .serif))
                .foregroundStyle(LevelChrome.ivory)
                .monospacedDigit()
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 6)
        .background(LevelChrome.night, in: Capsule())
        .overlay {
            Capsule().strokeBorder(LevelChrome.gold, lineWidth: 1.5)
        }
    }
}

/// Five-point star drawn in chrome gold, filled or hollow.
private struct LevelStarShape: Shape {
    func path(in rect: CGRect) -> Path {
        let center = CGPoint(x: rect.midX, y: rect.midY)
        let outer = min(rect.width, rect.height) / 2
        let inner = outer * 0.42
        var path = Path()
        for index in 0..<10 {
            let angle = Double(index) * .pi / 5 - .pi / 2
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

private struct LevelNodeStars: View {
    let filled: Int
    var total: Int = 3
    var size: CGFloat

    var body: some View {
        HStack(spacing: 2) {
            ForEach(1...total, id: \.self) { index in
                star(filled: index <= filled)
            }
        }
        .accessibilityLabel("\(filled) su \(total) stelle")
    }

    private func star(filled: Bool) -> some View {
        LevelStarShape()
            .fill(filled ? LevelChrome.gold : LevelChrome.night.opacity(0.55))
            .overlay {
                LevelStarShape()
                    .stroke(LevelChrome.gold.opacity(filled ? 0.95 : 0.78), lineWidth: filled ? 0.6 : 1.1)
            }
            .frame(width: size, height: size)
            .shadow(color: .black.opacity(filled ? 0.45 : 0.55), radius: 1.5, y: 1)
            .opacity(filled ? 1 : 0.88)
    }
}

private struct LevelPathNode: View {
    let level: LevelDefinition
    let isUnlocked: Bool
    let isCleared: Bool
    let stars: Int
    let isCurrent: Bool
    var metrics: LevelPoseMetrics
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
                                        LevelChrome.ivory.opacity(0.5),
                                        LevelChrome.gold.opacity(0.22),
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
                        .frame(width: LevelLayout.plateSide, height: LevelLayout.plateSide)
                        .clipShape(Circle())
                        .overlay {
                            Circle()
                                .stroke(rimColor, lineWidth: isCurrent ? 3 : (isCleared ? 2.5 : 1.5))
                        }
                        .shadow(
                            color: isUnlocked
                                ? LevelChrome.gold.opacity(isCurrent ? 0.35 : (isCleared ? 0.55 : 0.22))
                                : .clear,
                            radius: isCurrent ? 14 : (isCleared ? 10 : 8),
                            y: 4
                        )
                        .saturation(plateSaturation)
                        .brightness(isUnlocked ? 0 : -0.22)

                    if isUnlocked {
                        Text("\(level.indexInChapter)")
                            .font(.system(size: 24, weight: .black, design: .serif))
                            .foregroundStyle(LevelChrome.ivory)
                            .monospacedDigit()
                            .shadow(color: .black.opacity(0.65), radius: 2, y: 1)
                    } else {
                        StorybookIcon(name: LevelIconAsset.lock, size: metrics.nodeLock)
                            .shadow(color: .black.opacity(0.6), radius: 4, y: 2)
                    }
                }
                .frame(height: 84)

                if isUnlocked {
                    LevelNodeStars(filled: stars, size: metrics.nodeStar)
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
        if isCurrent { return LevelChrome.ivory.opacity(0.9) }
        if isCleared { return LevelChrome.gold.opacity(0.92) }
        if isUnlocked { return LevelChrome.ivory.opacity(0.28) }
        return LevelChrome.ivory.opacity(0.1)
    }

    private var plateSaturation: Double {
        if !isUnlocked { return 0.2 }
        if isCleared { return 0.95 }
        return 1
    }
}
