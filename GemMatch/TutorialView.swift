import SwiftUI

struct TutorialView: View {
    let onFinish: () -> Void

    @State private var page = 0

    private var pages: [TutorialPage] {
        [
            TutorialPage(
                icon: "IconTutorialSwap",
                title: L10n.tr("tutorial.p1.title"),
                text: L10n.tr("tutorial.p1.text")
            ),
            TutorialPage(
                icon: "IconTutorialSpecial",
                title: L10n.tr("tutorial.p2.title"),
                text: L10n.tr("tutorial.p2.text")
            ),
            TutorialPage(
                icon: "IconTutorialObstacle",
                title: L10n.tr("tutorial.p3.title"),
                text: L10n.tr("tutorial.p3.text")
            ),
            TutorialPage(
                icon: "IconTutorialStory",
                title: L10n.tr("tutorial.p4.title"),
                text: L10n.tr("tutorial.p4.text")
            )
        ]
    }

    var body: some View {
        GeometryReader { geo in
            let canvas = DuoCanvas.resolve(in: geo)
            Group {
                if let fold = canvas.fold {
                    foldTutorial(fold: fold, canvas: canvas)
                } else {
                    tutorialStack(canvas: canvas)
                }
            }
            .frame(width: geo.size.width, height: geo.size.height)
        }
    }

    private func tutorialStack(canvas: DuoCanvas) -> some View {
        VStack(spacing: 0) {
            skipBar(canvas: canvas)
            tutorialPages(canvas: canvas)
            tutorialFooter(canvas: canvas)
        }
    }

    private func foldTutorial(fold: DuoFoldPanes, canvas: DuoCanvas) -> some View {
        DuoPaneSplit(fold: fold) {
            VStack(spacing: 0) {
                skipBar(canvas: canvas)
                tutorialPages(canvas: canvas)
            }
        } second: {
            VStack(spacing: 0) {
                Spacer(minLength: 8)
                tutorialFooter(canvas: canvas)
                Spacer(minLength: 8)
            }
        }
    }

    private func skipBar(canvas: DuoCanvas) -> some View {
        HStack {
            Spacer(minLength: 0)
            Button(action: finish) {
                Text(L10n.tr("tutorial.skip"))
                    .font(.system(size: 15, weight: .semibold, design: .serif))
                    .foregroundStyle(.white.opacity(0.55))
                    .padding(.horizontal, 8)
                    .frame(minWidth: 44, minHeight: 44)
                    .contentShape(Rectangle())
            }
            .buttonStyle(PressedButtonStyle())
            .accessibilityIdentifier("tutorial.skip")
        }
        .padding(.horizontal, canvas.isRegularWidth ? 32 : 20)
        .padding(.top, canvas.isShort ? 4 : 8)
        .frame(minHeight: 44, alignment: .center)
        .zIndex(1)
    }

    private func tutorialPages(canvas: DuoCanvas) -> some View {
        TabView(selection: $page) {
            ForEach(Array(pages.enumerated()), id: \.offset) { index, item in
                pageContent(item, canvas: canvas)
                    .tag(index)
            }
        }
        .tabViewStyle(.page(indexDisplayMode: .never))
        .clipped()
    }

    private func tutorialFooter(canvas: DuoCanvas) -> some View {
        VStack(spacing: canvas.isShort ? 12 : 18) {
            HStack(spacing: 8) {
                ForEach(0..<pages.count, id: \.self) { index in
                    Capsule()
                        .fill(index == page ? Color.white : Color.white.opacity(0.25))
                        .frame(width: index == page ? 22 : 8, height: 8)
                        .animation(.spring(response: 0.3, dampingFraction: 0.7), value: page)
                }
            }

            StorybookPrimaryButton(
                page < pages.count - 1 ? L10n.tr("tutorial.next") : L10n.tr("tutorial.start")
            ) {
                if page < pages.count - 1 {
                    withAnimation(.easeInOut(duration: 0.25)) {
                        page += 1
                    }
                } else {
                    finish()
                }
            }
            .frame(maxWidth: canvas.isRegularWidth ? 420 : .infinity)
        }
        .padding(.horizontal, canvas.isRegularWidth ? 32 : 24)
        .padding(.bottom, canvas.isShort ? 16 : 28)
    }

    private func pageContent(_ item: TutorialPage, canvas: DuoCanvas) -> some View {
        let compact = canvas.isShort
        let iconSize: CGFloat = {
            if compact { return 72 }
            if canvas.isRegularWidth { return 112 }
            return 96
        }()

        return VStack(spacing: 0) {
            Spacer(minLength: compact ? 4 : 10)

            StorybookPanel {
                VStack(spacing: compact ? 10 : 16) {
                    StorybookIcon(name: item.icon, size: iconSize)

                    Text(item.title)
                        .font(.system(size: compact ? 24 : (canvas.isRegularWidth ? 32 : 28), weight: .black, design: .serif))
                        .foregroundStyle(.white)
                        .multilineTextAlignment(.center)
                        .minimumScaleFactor(0.78)
                        .lineLimit(3)

                    Text(item.text)
                        .font(.system(size: compact ? 14 : (canvas.isRegularWidth ? 17 : 16), weight: .medium, design: .serif))
                        .foregroundStyle(.white.opacity(0.85))
                        .multilineTextAlignment(.center)
                        .fixedSize(horizontal: false, vertical: true)
                        .minimumScaleFactor(0.82)
                }
                .frame(maxWidth: .infinity)
            }
            .frame(maxWidth: canvas.isRegularWidth ? 560 : .infinity)

            Spacer(minLength: compact ? 4 : 10)
        }
        .padding(.horizontal, canvas.fold == nil ? (canvas.isRegularWidth ? 36 : 18) : 12)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    private func finish() {
        withAnimation(.easeInOut(duration: 0.3)) {
            onFinish()
        }
    }
}

private struct TutorialPage {
    let icon: String
    let title: String
    let text: String
}

#Preview {
    ZStack {
        Color.black.ignoresSafeArea()
        TutorialView(onFinish: {})
    }
}
