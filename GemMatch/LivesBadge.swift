import Combine
import SwiftUI

struct LivesBadge: View {
    @Bindable var progress: LevelProgressStore
    var compact: Bool = false

    @State private var tick = 0

    private let timer = Timer.publish(every: 1, on: .main, in: .common).autoconnect()

    private var showRegenTimer: Bool {
        !progress.hasInfiniteLives
            && progress.lives < LevelProgressStore.maxLives
            && progress.nextLifeCountdownText != nil
    }

    var body: some View {
        HStack(spacing: compact ? 5 : 8) {
            Image(systemName: heartIcon)
                .foregroundStyle(heartColor)

            Text(livesLabel)
                .font(.system(size: compact ? 13 : 14, weight: .bold, design: .rounded))
                .foregroundStyle(.white)
                .monospacedDigit()
                .lineLimit(1)

            if progress.hasInfiniteLives, let countdown = progress.infiniteLivesCountdownText {
                timerChip(
                    systemImage: "infinity",
                    countdown: countdown,
                    color: .yellow.opacity(0.9)
                )
                .id(tick)
            } else if showRegenTimer, let countdown = progress.nextLifeCountdownText {
                timerChip(
                    systemImage: "clock.fill",
                    countdown: countdown,
                    color: .white.opacity(0.75)
                )
                .id(tick)
                .accessibilityLabel(L10n.trf("a11y.next_life", countdown))
            }
        }
        .padding(.horizontal, compact ? 10 : 12)
        .padding(.vertical, compact ? 6 : 8)
        .background(.white.opacity(0.1), in: Capsule())
        .fixedSize(horizontal: true, vertical: false)
        .layoutPriority(1)
        .onReceive(timer) { _ in
            progress.refreshLives()
            tick &+= 1
        }
        .onAppear {
            progress.refreshLives()
        }
        .accessibilityLabel(accessibilityLabel)
    }

    private func timerChip(systemImage: String, countdown: String, color: Color) -> some View {
        HStack(spacing: 3) {
            Image(systemName: systemImage)
                .font(.system(size: compact ? 10 : 11, weight: .semibold))
            Text(countdown)
                .font(.system(size: compact ? 11 : 12, weight: .semibold, design: .rounded))
                .monospacedDigit()
                .lineLimit(1)
                .fixedSize(horizontal: true, vertical: false)
        }
        .foregroundStyle(color)
        .padding(.leading, 2)
    }

    private var heartIcon: String {
        if progress.hasInfiniteLives { return "heart.fill" }
        return progress.lives > 0 ? "heart.fill" : "heart.slash.fill"
    }

    private var heartColor: Color {
        if progress.hasInfiniteLives { return .yellow }
        return progress.lives > 0 ? Color.pink : Color.white.opacity(0.45)
    }

    private var livesLabel: String {
        if progress.hasInfiniteLives {
            return "∞"
        }
        if progress.lives > LevelProgressStore.maxLives {
            return "\(progress.lives)"
        }
        return "\(progress.lives)/\(LevelProgressStore.maxLives)"
    }

    private var accessibilityLabel: String {
        if progress.hasInfiniteLives, let countdown = progress.infiniteLivesCountdownText {
            return L10n.trf("a11y.lives_infinite", countdown)
        }
        if showRegenTimer, let countdown = progress.nextLifeCountdownText {
            return L10n.trf("a11y.lives_timer", progress.lives, LevelProgressStore.maxLives, countdown)
        }
        return L10n.trf("a11y.lives", progress.lives, LevelProgressStore.maxLives)
    }
}
