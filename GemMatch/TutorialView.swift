import SwiftUI

struct TutorialView: View {
    let onFinish: () -> Void

    @State private var page = 0

    private var pages: [TutorialPage] {
        [
            TutorialPage(
                icon: "hand.draw.fill",
                title: L10n.tr("tutorial.p1.title"),
                text: L10n.tr("tutorial.p1.text")
            ),
            TutorialPage(
                icon: "bolt.fill",
                title: L10n.tr("tutorial.p2.title"),
                text: L10n.tr("tutorial.p2.text")
            ),
            TutorialPage(
                icon: "book.fill",
                title: L10n.tr("tutorial.p3.title"),
                text: L10n.tr("tutorial.p3.text")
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
            Spacer()
            Button(L10n.tr("tutorial.skip")) {
                finish()
            }
            .font(.system(size: 15, weight: .semibold, design: .rounded))
            .foregroundStyle(.white.opacity(0.55))
            .buttonStyle(PressedButtonStyle())
        }
        .padding(.horizontal, canvas.isRegularWidth ? 32 : 20)
        .padding(.top, 8)
    }

    private func tutorialPages(canvas: DuoCanvas) -> some View {
        TabView(selection: $page) {
            ForEach(Array(pages.enumerated()), id: \.offset) { index, item in
                pageContent(item, canvas: canvas)
                    .tag(index)
            }
        }
        .tabViewStyle(.page(indexDisplayMode: .never))
    }

    private func tutorialFooter(canvas: DuoCanvas) -> some View {
        VStack(spacing: 18) {
            HStack(spacing: 8) {
                ForEach(0..<pages.count, id: \.self) { index in
                    Capsule()
                        .fill(index == page ? Color.white : Color.white.opacity(0.25))
                        .frame(width: index == page ? 22 : 8, height: 8)
                        .animation(.spring(response: 0.3, dampingFraction: 0.7), value: page)
                }
            }

            Button {
                if page < pages.count - 1 {
                    withAnimation(.easeInOut(duration: 0.25)) {
                        page += 1
                    }
                } else {
                    finish()
                }
            } label: {
                Text(page < pages.count - 1 ? L10n.tr("tutorial.next") : L10n.tr("tutorial.start"))
                    .font(.system(size: 17, weight: .bold, design: .rounded))
                    .foregroundStyle(.white)
                    .frame(maxWidth: canvas.isRegularWidth ? 420 : .infinity)
                    .padding(.vertical, 15)
                    .background(
                        LinearGradient(colors: [.pink, .orange], startPoint: .leading, endPoint: .trailing),
                        in: RoundedRectangle(cornerRadius: 16, style: .continuous)
                    )
            }
            .buttonStyle(PressedButtonStyle())
        }
        .padding(.horizontal, canvas.isRegularWidth ? 32 : 24)
        .padding(.bottom, canvas.isShort ? 16 : 28)
    }

    private func pageContent(_ item: TutorialPage, canvas: DuoCanvas) -> some View {
        VStack(spacing: canvas.isRegularWidth ? 26 : 22) {
            Spacer()

            ZStack {
                Circle()
                    .fill(.white.opacity(0.08))
                    .frame(width: canvas.isRegularWidth ? 148 : 120, height: canvas.isRegularWidth ? 148 : 120)
                Image(systemName: item.icon)
                    .font(.system(size: canvas.isRegularWidth ? 54 : 44, weight: .bold))
                    .foregroundStyle(
                        LinearGradient(colors: [.pink, .orange], startPoint: .topLeading, endPoint: .bottomTrailing)
                    )
            }

            Text(item.title)
                .font(.system(size: canvas.isRegularWidth ? 34 : 30, weight: .black, design: .rounded))
                .foregroundStyle(.white)
                .multilineTextAlignment(.center)

            Text(item.text)
                .font(.system(size: canvas.isRegularWidth ? 18 : 16, weight: .medium, design: .rounded))
                .foregroundStyle(.white.opacity(0.75))
                .multilineTextAlignment(.center)
                .padding(.horizontal, 12)
                .frame(maxWidth: canvas.isRegularWidth ? 640 : .infinity)
                .fixedSize(horizontal: false, vertical: true)

            Spacer()
            Spacer()
        }
        .padding(.horizontal, canvas.isRegularWidth ? 40 : 28)
        .frame(maxWidth: .infinity)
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
