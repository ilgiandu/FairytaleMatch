import SwiftUI

/// Victory ceremony: empty stars fill one-by-one up to `earned`.
struct VictoryStarsView: View {
    let earned: Int
    var total: Int = 3
    var size: CGFloat = 42
    var spacing: CGFloat = 14
    /// When false, show the final filled stars immediately (e.g. after returning from an ad).
    var playCeremony: Bool = true
    var showsTitle: Bool = true
    var onFinished: (() -> Void)? = nil

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var revealedCount = 0
    @State private var bounceIndex: Int?
    @State private var titleVisible = false
    @State private var ceremonyGeneration = 0

    var body: some View {
        VStack(spacing: 18) {
            Text(L10n.tr("game.level_cleared"))
                .font(.system(size: 32, weight: .black, design: .rounded))
                .foregroundStyle(.white)
                .opacity(titleVisible ? 1 : 0)
                .scaleEffect(MotionPolicy.victoryChromeScale(visible: titleVisible, reduceMotion: reduceMotion))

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
        .onChange(of: showsTitle) { _, visible in
            guard visible else { return }
            withAnimation(MotionPolicy.victoryChromeAnimation(reduceMotion: reduceMotion)) {
                titleVisible = true
            }
        }
    }

    private func showFinalState() {
        ceremonyGeneration += 1
        revealedCount = max(0, min(total, earned))
        titleVisible = showsTitle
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
                .scaleEffect(
                    MotionPolicy.victoryStarScale(
                        filled: isFilled,
                        bouncing: isBouncing,
                        reduceMotion: reduceMotion
                    )
                )
                .shadow(color: isFilled ? Color.orange.opacity(0.55) : .clear, radius: isBouncing ? 12 : 4, y: 2)

            if isBouncing, MotionPolicy.allowsVictoryStarPop(reduceMotion: reduceMotion) {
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
        ceremonyGeneration += 1
        let generation = ceremonyGeneration
        titleVisible = false
        revealedCount = 0
        bounceIndex = nil

        let count = max(0, min(total, earned))
        if reduceMotion {
            withAnimation(MotionPolicy.victoryStarAnimation(reduceMotion: true)) {
                revealedCount = count
            }
            DispatchQueue.main.asyncAfter(
                deadline: .now() + Double(MotionPolicy.victoryReduceMotionFadeMilliseconds) / 1_000
            ) {
                guard generation == ceremonyGeneration else { return }
                onFinished?()
            }
            return
        }

        guard count > 0 else {
            onFinished?()
            return
        }

        for step in 1...count {
            let delay = Double(step - 1) * Double(MotionPolicy.victoryStarIntervalMilliseconds) / 1_000
            DispatchQueue.main.asyncAfter(deadline: .now() + delay) {
                guard generation == ceremonyGeneration, playCeremony else { return }
                withAnimation(MotionPolicy.victoryStarAnimation(reduceMotion: false)) {
                    revealedCount = step
                    bounceIndex = step
                }
                GameFeedback.match(combo: step, createdSpecial: step == count)
                DispatchQueue.main.asyncAfter(
                    deadline: .now() + Double(MotionPolicy.victoryStarBounceMilliseconds) / 1_000
                ) {
                    guard generation == ceremonyGeneration else { return }
                    withAnimation(.easeOut(duration: 0.16)) {
                        if bounceIndex == step {
                            bounceIndex = nil
                        }
                    }
                }
                if step == count {
                    DispatchQueue.main.asyncAfter(
                        deadline: .now() + Double(MotionPolicy.victoryStarSettleMilliseconds) / 1_000
                    ) {
                        guard generation == ceremonyGeneration else { return }
                        onFinished?()
                    }
                }
            }
        }
    }
}
