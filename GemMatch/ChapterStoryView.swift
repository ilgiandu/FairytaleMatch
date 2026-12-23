import SwiftUI

enum ChapterStoryMode {
    case intro
    case outro
}

enum StoryArt {
    /// Storybook plate for a chapter beat.
    static func illustration(for chapter: ChapterDefinition, mode: ChapterStoryMode) -> String? {
        let suffix = mode == .intro ? "Intro" : "Outro"
        switch chapter.adventureId {
        case AdventureID.primordial:
            return "StoryPrimordialCh\(chapter.id)\(suffix)"
        case AdventureID.shadowSea:
            return "StoryShadowSeaCh\(chapter.id)\(suffix)"
        default:
            return nil
        }
    }
}

struct ChapterStoryView: View {
    let chapter: ChapterDefinition
    let mode: ChapterStoryMode
    let onContinue: () -> Void
    var onSkipToMap: (() -> Void)? = nil

    private var illustrationName: String? {
        StoryArt.illustration(for: chapter, mode: mode)
    }

    var body: some View {
        GeometryReader { geo in
            let canvas = DuoCanvas.resolve(in: geo)
            Group {
                if let fold = canvas.fold {
                    foldStory(fold: fold, canvas: canvas)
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
                if let illustrationName {
                    storyIllustration(
                        named: illustrationName,
                        maxHeight: max(120, fold.first.height - 24),
                        fillsHeight: true
                    )
                    .padding(12)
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

    private func storybookPage(canvas: DuoCanvas) -> some View {
        Group {
            if canvas.usesSplitHub, let illustrationName {
                HStack(alignment: .top, spacing: 0) {
                    storyIllustration(named: illustrationName, maxHeight: min(canvas.size.height - 120, 420), fillsHeight: true)
                        .frame(maxWidth: canvas.size.width * 0.46)
                    storyCopy(compact: false)
                }
            } else {
                VStack(alignment: .leading, spacing: 0) {
                    if let illustrationName {
                        storyIllustration(
                            named: illustrationName,
                            maxHeight: canvas.isShort ? min(128, canvas.size.height * 0.20) : 300,
                            fillsHeight: false
                        )
                    }
                    storyCopy(compact: canvas.isShort)
                }
            }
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

            if let onSkipToMap {
                Button(action: onSkipToMap) {
                    Text(mode == .intro ? L10n.tr("story.skip_map") : L10n.tr("story.back_chapters"))
                        .font(.system(size: 14, weight: .semibold, design: .rounded))
                        .foregroundStyle(.white.opacity(0.7))
                }
            }
        }
    }
}
