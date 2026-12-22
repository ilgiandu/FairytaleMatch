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
        VStack(spacing: 0) {
            HStack {
                Spacer()
                Button(L10n.tr("tutorial.skip")) {
                    finish()
                }
                .font(.system(size: 15, weight: .semibold, design: .rounded))
                .foregroundStyle(.white.opacity(0.55))
            }
            .padding(.horizontal, 20)
            .padding(.top, 8)

            TabView(selection: $page) {
                ForEach(Array(pages.enumerated()), id: \.offset) { index, item in
                    pageContent(item)
                        .tag(index)
                }
            }
            .tabViewStyle(.page(indexDisplayMode: .never))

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
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 15)
                        .background(
                            LinearGradient(colors: [.pink, .orange], startPoint: .leading, endPoint: .trailing),
                            in: RoundedRectangle(cornerRadius: 16, style: .continuous)
                        )
                }
            }
            .padding(.horizontal, 24)
            .padding(.bottom, 28)
        }
    }

    private func pageContent(_ item: TutorialPage) -> some View {
        VStack(spacing: 22) {
            Spacer()

            ZStack {
                Circle()
                    .fill(.white.opacity(0.08))
                    .frame(width: 120, height: 120)
                Image(systemName: item.icon)
                    .font(.system(size: 44, weight: .bold))
                    .foregroundStyle(
                        LinearGradient(colors: [.pink, .orange], startPoint: .topLeading, endPoint: .bottomTrailing)
                    )
            }

            Text(item.title)
                .font(.system(size: 30, weight: .black, design: .rounded))
                .foregroundStyle(.white)
                .multilineTextAlignment(.center)

            Text(item.text)
                .font(.system(size: 16, weight: .medium, design: .rounded))
                .foregroundStyle(.white.opacity(0.75))
                .multilineTextAlignment(.center)
                .padding(.horizontal, 12)
                .fixedSize(horizontal: false, vertical: true)

            Spacer()
            Spacer()
        }
        .padding(.horizontal, 28)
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
