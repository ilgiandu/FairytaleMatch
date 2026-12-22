import SwiftUI

/// Victory ceremony: empty stars fill one-by-one up to `earned`.
struct VictoryStarsView: View {
    let earned: Int
    var total: Int = 3
    var size: CGFloat = 42
    var spacing: CGFloat = 14
    /// When false, show the final filled stars immediately (e.g. after returning from an ad).
    var playCeremony: Bool = true
    var onFinished: (() -> Void)? = nil

    @State private var revealedCount = 0
    @State private var bounceIndex: Int?
    @State private var titleVisible = false

    var body: some View {
        VStack(spacing: 18) {
            Text(L10n.tr("game.level_cleared"))
                .font(.system(size: 32, weight: .black, design: .rounded))
                .foregroundStyle(.white)
                .opacity(titleVisible ? 1 : 0)
                .offset(y: titleVisible ? 0 : 12)
                .scaleEffect(titleVisible ? 1 : 0.92)

            HStack(spacing: spacing) {
                ForEach(1...total, id: \.self) { index in
                    star(for: index)
                }
            }
            .accessibilityElement(children: .ignore)
            .accessibilityLabel("\(earned)/\(total)")
        }
        .onAppear {
            if playCeremony {
                runCeremony()
            } else {
                showFinalState()
            }
        }
        .onChange(of: earned) { _, _ in
            if playCeremony {
                revealedCount = 0
                bounceIndex = nil
                titleVisible = false
                runCeremony()
            } else {
                showFinalState()
            }
        }
        .onChange(of: playCeremony) { _, shouldPlay in
            if !shouldPlay {
                showFinalState()
            }
        }
    }

    private func showFinalState() {
        revealedCount = max(0, min(total, earned))
        titleVisible = true
        bounceIndex = nil
    }

    private func star(for index: Int) -> some View {
        let isFilled = index <= revealedCount
        let isBouncing = bounceIndex == index

        return ZStack {
            Image(systemName: "star.fill")
                .font(.system(size: size, weight: .bold))
                .foregroundStyle(Color.white.opacity(0.18))

            Image(systemName: "star.fill")
                .font(.system(size: size, weight: .bold))
                .foregroundStyle(starGradient)
                .opacity(isFilled ? 1 : 0)
                .scaleEffect(isFilled ? (isBouncing ? 1.28 : 1) : 0.35)
                .shadow(color: isFilled ? Color.orange.opacity(0.55) : .clear, radius: isBouncing ? 12 : 4, y: 2)

            if isBouncing {
                Image(systemName: "sparkle")
                    .font(.system(size: size * 0.35, weight: .bold))
                    .foregroundStyle(.white)
                    .offset(x: size * 0.42, y: -size * 0.42)
                    .transition(.scale.combined(with: .opacity))
            }
        }
        .frame(width: size + 8, height: size + 8)
    }

    private var starGradient: LinearGradient {
        LinearGradient(
            colors: [
                Color(red: 1.0, green: 0.92, blue: 0.45),
                Color(red: 1.0, green: 0.72, blue: 0.15),
                Color(red: 1.0, green: 0.45, blue: 0.12)
            ],
            startPoint: .top,
            endPoint: .bottom
        )
    }

    private func runCeremony() {
        withAnimation(.spring(response: 0.45, dampingFraction: 0.78)) {
            titleVisible = true
        }

        let count = max(0, min(total, earned))
        guard count > 0 else {
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.35) {
                onFinished?()
            }
            return
        }

        for step in 1...count {
            let delay = 0.35 + Double(step - 1) * 0.42
            DispatchQueue.main.asyncAfter(deadline: .now() + delay) {
                withAnimation(.spring(response: 0.38, dampingFraction: 0.52)) {
                    revealedCount = step
                    bounceIndex = step
                }
                GameFeedback.match(combo: step, createdSpecial: step == count)
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.28) {
                    withAnimation(.easeOut(duration: 0.2)) {
                        if bounceIndex == step {
                            bounceIndex = nil
                        }
                    }
                }
                if step == count {
                    DispatchQueue.main.asyncAfter(deadline: .now() + 0.35) {
                        onFinished?()
                    }
                }
            }
        }
    }
}
