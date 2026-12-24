import SwiftUI

enum ChapterStoryMode {
    case intro
    case outro
}

enum StoryArt {
    /// Storybook plate for a chapter beat.
    /// Two-column layouts use the vertical plate; single-column layouts keep the original.
    static func illustration(
        for chapter: ChapterDefinition,
        mode: ChapterStoryMode,
        twoColumn: Bool = false
    ) -> String? {
        let suffix = mode == .intro ? "Intro" : "Outro"
        let base: String
        switch chapter.adventureId {
        case AdventureID.primordial:
            base = "StoryPrimordialCh\(chapter.id)\(suffix)"
        case AdventureID.shadowSea:
            base = "StoryShadowSeaCh\(chapter.id)\(suffix)"
        default:
            return nil
        }
        return twoColumn ? "\(base)Verticale" : base
    }
}

/// Two-column plate: the drawing sits on the page and dissolves into the paper.
struct DissolvedStoryPlate: View {
    let name: String

    var body: some View {
        GeometryReader { geo in
            let plate = fittedPlateSize(in: geo.size)
            let fade = Self.edgeFade(for: plate)
            ZStack {
                paperFill
                Image(name)
                    .resizable()
                    .interpolation(.high)
                    .frame(width: plate.width, height: plate.height)
                    .mask {
                        dissolveMask(size: plate, fade: fade)
                    }
            }
            .frame(width: geo.size.width, height: geo.size.height)
        }
        .accessibilityHidden(true)
    }

    /// Soft edge wide enough to blend into the page, short of the main subject.
    static func edgeFade(for size: CGSize) -> CGFloat {
        let shorter = min(size.width, size.height)
        guard shorter > 0 else { return 0 }
        return min(max(shorter * 0.16, 32), 78)
    }

    private var paperFill: some View {
        LinearGradient(
            colors: [
                Color(red: 0.97, green: 0.93, blue: 0.84),
                Color(red: 0.93, green: 0.87, blue: 0.74),
                Color(red: 0.90, green: 0.82, blue: 0.66)
            ],
            startPoint: .topLeading,
            endPoint: .bottomTrailing
        )
    }

    private func fittedPlateSize(in bounds: CGSize) -> CGSize {
        let imageSize = CGSize(width: 1024, height: 1365)
        guard bounds.width > 0, bounds.height > 0 else { return bounds }
        let scale = min(bounds.width / imageSize.width, bounds.height / imageSize.height)
        return CGSize(width: imageSize.width * scale, height: imageSize.height * scale)
    }

    private func dissolveMask(size: CGSize, fade: CGFloat) -> some View {
        Rectangle()
            .fill(
                LinearGradient(
                    stops: fadeStops(length: size.width, fade: fade),
                    startPoint: .leading,
                    endPoint: .trailing
                )
            )
            .mask {
                LinearGradient(
                    stops: fadeStops(length: size.height, fade: fade),
                    startPoint: .top,
                    endPoint: .bottom
                )
            }
    }

    private func fadeStops(length: CGFloat, fade: CGFloat) -> [Gradient.Stop] {
        let t = min(0.42, fade / max(length, 1))
        return [
            .init(color: .clear, location: 0),
            .init(color: .white.opacity(0.18), location: t * 0.28),
            .init(color: .white.opacity(0.52), location: t * 0.55),
            .init(color: .white.opacity(0.84), location: t * 0.80),
            .init(color: .white, location: t),
            .init(color: .white, location: 1 - t),
            .init(color: .white.opacity(0.84), location: 1 - t * 0.80),
            .init(color: .white.opacity(0.52), location: 1 - t * 0.55),
            .init(color: .white.opacity(0.18), location: 1 - t * 0.28),
            .init(color: .clear, location: 1)
        ]
    }
}

struct ChapterStoryView: View {
    let chapter: ChapterDefinition
    let mode: ChapterStoryMode
    let onContinue: () -> Void
    var onSkipToMap: (() -> Void)? = nil

    private func illustrationName(twoColumn: Bool) -> String? {
        StoryArt.illustration(for: chapter, mode: mode, twoColumn: twoColumn)
    }

    var body: some View {
        GeometryReader { geo in
            let canvas = DuoCanvas.resolve(in: geo)
            Group {
                if let fold = canvas.fold {
                    foldStory(fold: fold, canvas: canvas)
                } else if canvas.usesSplitHub {
                    landscapeStory(canvas: canvas)
                } else {
                    VStack(spacing: 0) {
                        ScrollView(showsIndicators: false) {
                            storybookPage(canvas: canvas)
                                .padding(.horizontal, canvas.isRegularWidth ? 28 : 18)
                                .padding(.top, canvas.isShort ? 6 : 10)
                                .padding(.bottom, canvas.isShort ? 12 : 20)
                        }

                        footerActions(compact: canvas.isShort)
                            .padding(.horizontal, canvas.isRegularWidth ? 28 : 22)
                            .padding(.top, canvas.isShort ? 6 : 8)
                            .padding(.bottom, canvas.isShort ? 12 : 26)
                    }
                }
            }
            .frame(width: geo.size.width, height: geo.size.height)
        }
    }

    private func foldStory(fold: DuoFoldPanes, canvas: DuoCanvas) -> some View {
        DuoPaneSplit(fold: fold) {
            Group {
                if canvas.usesTwoColumnLayout, let illustrationName = illustrationName(twoColumn: true) {
                    DissolvedStoryPlate(name: illustrationName)
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                        .background { storyPageBackground }
                        .padding(12)
                } else if let illustrationName = illustrationName(twoColumn: false) {
                    fittedIllustration(named: illustrationName)
                        .padding(12)
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                } else {
                    storyCopy(compact: true)
                        .background { storyPageBackground }
                        .padding(12)
                }
            }
        } second: {
            VStack(spacing: 0) {
                ScrollView(showsIndicators: false) {
                    storyCopy(compact: fold.axis == .horizontal || canvas.isShort)
                        .background { storyPageBackground }
                        .padding(.horizontal, 12)
                        .padding(.top, 10)
                        .padding(.bottom, 8)
                }
                footerActions(compact: true)
                    .padding(.horizontal, 16)
                    .padding(.top, 6)
                    .padding(.bottom, 10)
            }
        }
    }

    private func landscapeStory(canvas: DuoCanvas) -> some View {
        VStack(spacing: 0) {
            Group {
                if let illustrationName = illustrationName(twoColumn: true) {
                    GeometryReader { geo in
                        HStack(alignment: .center, spacing: 0) {
                            DissolvedStoryPlate(name: illustrationName)
                                .frame(width: geo.size.width * 0.54, height: geo.size.height)
                            Rectangle()
                                .fill(Color(red: 0.72, green: 0.55, blue: 0.28).opacity(0.28))
                                .frame(width: 1)
                                .padding(.vertical, 18)
                            ScrollView(showsIndicators: false) {
                                storyCopy(compact: false)
                            }
                            .frame(width: max(0, geo.size.width * 0.46 - 1), height: geo.size.height)
                        }
                    }
                } else {
                    ScrollView(showsIndicators: false) {
                        storyCopy(compact: false)
                    }
                }
            }
            .background { storyPageBackground }
            .clipShape(RoundedRectangle(cornerRadius: 26, style: .continuous))
            .padding(.horizontal, 28)
            .padding(.top, 10)
            .padding(.bottom, 8)
            .frame(maxWidth: .infinity, maxHeight: .infinity)

            footerActions(compact: true)
                .padding(.leading, 28)
                .padding(.trailing, 36)
                .padding(.top, 6)
                .padding(.bottom, 12)
        }
    }

    private func storybookPage(canvas: DuoCanvas) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            if let illustrationName = illustrationName(twoColumn: false) {
                storyIllustration(
                    named: illustrationName,
                    maxHeight: canvas.isShort ? min(128, canvas.size.height * 0.20) : 300,
                    fillsHeight: false
                )
            }
            storyCopy(compact: canvas.isShort)
        }
        .background { storyPageBackground }
        .overlay(alignment: .leading) {
            LinearGradient(
                colors: [
                    Color(red: 0.45, green: 0.28, blue: 0.12).opacity(0.18),
                    .clear
                ],
                startPoint: .leading,
                endPoint: .trailing
            )
            .frame(width: 14)
            .clipShape(RoundedRectangle(cornerRadius: 26, style: .continuous))
            .allowsHitTesting(false)
        }
    }

    private func storyCopy(compact: Bool) -> some View {
            VStack(alignment: .leading, spacing: compact ? 8 : 12) {
                Text(mode == .intro ? L10n.trf("story.chapter_n", chapter.id) : L10n.tr("story.completed"))
                    .font(.system(size: 12, weight: .bold, design: .rounded))
                    .tracking(1.2)
                    .textCase(.uppercase)
                    .foregroundStyle(
                        LinearGradient(
                            colors: [
                                Color(red: 0.85, green: 0.55, blue: 0.18),
                                Color(red: 1.0, green: 0.78, blue: 0.35)
                            ],
                            startPoint: .leading,
                            endPoint: .trailing
                        )
                    )

                Text(chapter.title)
                    .font(.system(size: compact ? 26 : 30, weight: .black, design: .serif))
                    .foregroundStyle(Color(red: 0.16, green: 0.11, blue: 0.08))
                    .lineLimit(2)
                    .minimumScaleFactor(0.85)

                Text(chapter.subtitle)
                    .font(.system(size: compact ? 14 : 15, weight: .medium, design: .serif))
                    .italic()
                    .foregroundStyle(Color(red: 0.38, green: 0.28, blue: 0.18).opacity(0.85))

                Rectangle()
                    .fill(
                        LinearGradient(
                            colors: [
                                Color(red: 0.72, green: 0.55, blue: 0.28).opacity(0.55),
                                Color(red: 0.72, green: 0.55, blue: 0.28).opacity(0.08)
                            ],
                            startPoint: .leading,
                            endPoint: .trailing
                        )
                    )
                    .frame(height: 1)
                    .padding(.vertical, 4)

                Text(mode == .intro ? chapter.introStory : chapter.outroStory)
                    .font(.system(size: compact ? 15 : 16, weight: .regular, design: .serif))
                    .foregroundStyle(Color(red: 0.22, green: 0.16, blue: 0.12).opacity(0.92))
                    .lineSpacing(compact ? 4 : 6)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
            .padding(.horizontal, 20)
            .padding(.top, compact ? 12 : 16)
            .padding(.bottom, compact ? 16 : 22)
    }

    private var storyPageBackground: some View {
            RoundedRectangle(cornerRadius: 26, style: .continuous)
                .fill(
                    LinearGradient(
                        colors: [
                            Color(red: 0.97, green: 0.93, blue: 0.84),
                            Color(red: 0.93, green: 0.87, blue: 0.74),
                            Color(red: 0.90, green: 0.82, blue: 0.66)
                        ],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                )
                .overlay {
                    RoundedRectangle(cornerRadius: 26, style: .continuous)
                        .stroke(
                            LinearGradient(
                                colors: [
                                    Color(red: 1.0, green: 0.92, blue: 0.65).opacity(0.7),
                                    Color(red: 0.55, green: 0.38, blue: 0.18).opacity(0.45),
                                    Color(red: 0.35, green: 0.24, blue: 0.12).opacity(0.35)
                                ],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            ),
                            lineWidth: 1.5
                        )
                }
                .shadow(color: .black.opacity(0.35), radius: 18, y: 10)
    }

    private func fittedIllustration(named name: String) -> some View {
        GeometryReader { geo in
            ZStack {
                Image(name)
                    .resizable()
                    .scaledToFill()
                    .frame(width: geo.size.width, height: geo.size.height)
                    .clipped()
                    .blur(radius: 20)
                    .overlay(Color(red: 0.18, green: 0.12, blue: 0.08).opacity(0.22))

                Image(name)
                    .resizable()
                    .interpolation(.high)
                    .scaledToFit()
                    .frame(width: max(0, geo.size.width - 20), height: max(0, geo.size.height - 20))
                    .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                    .shadow(color: .black.opacity(0.28), radius: 10, y: 4)
            }
            .frame(width: geo.size.width, height: geo.size.height)
        }
        .accessibilityHidden(true)
    }

    private func storyIllustration(named name: String, maxHeight: CGFloat, fillsHeight: Bool) -> some View {
        Color.clear
            .aspectRatio(fillsHeight ? nil : 16.0 / 9.0, contentMode: .fit)
            .frame(maxWidth: .infinity, maxHeight: maxHeight)
            .frame(minHeight: fillsHeight ? maxHeight : nil)
            .overlay {
                Image(name)
                    .resizable()
                    .scaledToFill()
            }
            .clipped()
            .overlay(alignment: .bottom) {
                LinearGradient(
                    colors: [
                        .clear,
                        Color(red: 0.95, green: 0.90, blue: 0.78).opacity(0.55),
                        Color(red: 0.95, green: 0.90, blue: 0.78)
                    ],
                    startPoint: .top,
                    endPoint: .bottom
                )
                .frame(height: 72)
            }
            .overlay(alignment: .top) {
                LinearGradient(
                    colors: [
                        Color.black.opacity(0.18),
                        .clear
                    ],
                    startPoint: .top,
                    endPoint: .bottom
                )
                .frame(height: 28)
            }
            .clipShape(
                UnevenRoundedRectangle(
                    topLeadingRadius: 26,
                    bottomLeadingRadius: 0,
                    bottomTrailingRadius: 0,
                    topTrailingRadius: 26,
                    style: .continuous
                )
            )
            .accessibilityHidden(true)
    }

    private func footerActions(compact: Bool) -> some View {
        VStack(spacing: compact ? 8 : 12) {
            Button(action: onContinue) {
                Text(mode == .intro ? L10n.tr("story.start_chapter") : L10n.tr("story.continue"))
                    .font(.system(size: 17, weight: .bold, design: .rounded))
                    .foregroundStyle(.white)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, compact ? 13 : 15)
                    .background(
                        LinearGradient(
                            colors: [
                                Color(red: 0.95, green: 0.45, blue: 0.35),
                                Color(red: 1.0, green: 0.62, blue: 0.28)
                            ],
                            startPoint: .leading,
                            endPoint: .trailing
                        ),
                        in: RoundedRectangle(cornerRadius: 16, style: .continuous)
                    )
                    .shadow(color: Color.orange.opacity(0.35), radius: 10, y: 4)
            }
            .buttonStyle(PressedButtonStyle())

            if let onSkipToMap {
                Button(action: onSkipToMap) {
                    Text(mode == .intro ? L10n.tr("story.skip_map") : L10n.tr("story.back_chapters"))
                        .font(.system(size: 14, weight: .semibold, design: .rounded))
                        .foregroundStyle(.white.opacity(0.7))
                }
                .buttonStyle(PressedButtonStyle())
            }
        }
    }
}
