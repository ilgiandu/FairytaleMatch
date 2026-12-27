import SwiftUI

struct DailyStampCardView: View {
    @Bindable var progress: LevelProgressStore
    /// Non-nil when opened right after unlocking today's streak gem.
    let celebration: DailyStampEvent?
    let onDone: () -> Void

    @State private var revealedCount: Int
    @State private var showRewardAlert = false
    @State private var showComeBackAlert = false
    @State private var didRunCelebration = false

    init(progress: LevelProgressStore, celebration: DailyStampEvent?, onDone: @escaping () -> Void) {
        self.progress = progress
        self.celebration = celebration
        self.onDone = onDone
        let current = progress.displayedDailyStampCount
        if let celebration {
            _revealedCount = State(initialValue: max(0, celebration.stampCount - 1))
        } else {
            _revealedCount = State(initialValue: current)
        }
    }

    var body: some View {
        GeometryReader { geo in
            let canvas = DuoCanvas.resolve(in: geo)
            Group {
                if let fold = canvas.fold {
                    foldBody(fold: fold, canvas: canvas)
                } else if canvas.usesSplitHub {
                    landscapeBody
                } else {
                    stackedBody(compact: canvas.isShort)
                }
            }
            .frame(width: geo.size.width, height: geo.size.height)
        }
        .onAppear {
            progress.refreshDailyStampStreak()
            guard !didRunCelebration, let celebration else { return }
            didRunCelebration = true
            runCelebration(celebration)
        }
        .alert(rewardAlertTitle, isPresented: $showRewardAlert) {
            Button(L10n.tr("daily.stamp.continue"), role: .cancel) {
                showComeBackAlert = true
            }
        } message: {
            Text(rewardAlertMessage)
        }
        .alert(L10n.tr("daily.stamp.tomorrow_title"), isPresented: $showComeBackAlert) {
            Button(L10n.tr("daily.stamp.ok"), role: .cancel) {
                onDone()
            }
        } message: {
            Text(L10n.tr("daily.stamp.tomorrow_body"))
        }
    }

    private func stackedBody(compact: Bool) -> some View {
        VStack(spacing: 0) {
            header(compact: compact)
            ScrollView {
                VStack(spacing: compact ? 14 : 22) {
                    titleBlock
                    gemGrid(compact: compact)
                    milestonesCard
                }
                .padding(.horizontal, compact ? 16 : 20)
                .padding(.bottom, compact ? 18 : 28)
            }
        }
    }

    private var landscapeBody: some View {
        VStack(spacing: 0) {
            header(compact: false)
            HStack(alignment: .top, spacing: 20) {
                VStack(spacing: 14) {
                    titleBlock
                    gemGrid(compact: false)
                    Spacer(minLength: 0)
                }
                .frame(maxWidth: .infinity)

                ScrollView(showsIndicators: false) {
                    milestonesCard
                        .padding(.bottom, 16)
                }
                .frame(maxWidth: .infinity)
            }
            .padding(.horizontal, 28)
            .padding(.bottom, 16)
        }
    }

    private func foldBody(fold: DuoFoldPanes, canvas: DuoCanvas) -> some View {
        DuoPaneSplit(fold: fold) {
            VStack(spacing: 0) {
                header(compact: true)
                ScrollView(showsIndicators: false) {
                    VStack(spacing: 12) {
                        titleBlock
                        gemGrid(compact: fold.axis == .horizontal || canvas.isShort)
                    }
                    .padding(.horizontal, 16)
                    .padding(.bottom, 12)
                }
            }
        } second: {
            ScrollView(showsIndicators: false) {
                milestonesCard
                    .padding(.horizontal, 16)
                    .padding(.top, fold.axis == .vertical ? 18 : 8)
                    .padding(.bottom, 16)
            }
        }
    }

    private func header(compact: Bool) -> some View {
        HStack(alignment: .center, spacing: 12) {
            if celebration == nil {
                Button(action: onDone) {
                    Image(systemName: "chevron.left")
                        .font(.system(size: 17, weight: .bold))
                        .foregroundStyle(.white)
                        .frame(width: 44, height: 44)
                        .background(.black.opacity(0.35), in: Circle())
                }
                .buttonStyle(PressedButtonStyle())
                .accessibilityLabel(L10n.tr("a11y.back_menu"))
            } else {
                Color.clear.frame(width: 44, height: 44)
            }

            VStack(alignment: .leading, spacing: 4) {
                Text(L10n.tr("daily.stamp.title"))
                    .font(.system(size: compact ? 24 : 28, weight: .black, design: .serif))
                    .foregroundStyle(.white)
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)
                Text(L10n.tr("daily.stamp.subtitle"))
                    .font(.system(size: 13, weight: .medium, design: .serif))
                    .foregroundStyle(.white.opacity(0.7))
                    .lineLimit(2)
            }

            Spacer(minLength: 0)
        }
        .padding(.horizontal, compact ? 16 : 20)
        .padding(.top, compact ? 4 : 8)
        .padding(.bottom, compact ? 8 : 12)
    }

    private var titleBlock: some View {
        Text(L10n.trf("daily.stamp.progress", filledCount, LevelProgressStore.dailyStampSlots))
            .font(.system(size: 15, weight: .bold, design: .serif))
            .monospacedDigit()
            .foregroundStyle(Color(red: 1.0, green: 0.78, blue: 0.35))
            .frame(maxWidth: .infinity)
            .padding(.top, 4)
    }

    /// Revealed gems for UI (Debug unlock-all shows the full collection).
    private var filledCount: Int {
        #if DEBUG
        if celebration == nil, progress.debugUnlockAllContent {
            return LevelProgressStore.dailyStampSlots
        }
        #endif
        return revealedCount
    }

    private func gemGrid(compact: Bool) -> some View {
        let columns = Array(repeating: GridItem(.flexible(), spacing: compact ? 8 : 10), count: 5)
        return LazyVGrid(columns: columns, spacing: compact ? 10 : 14) {
            ForEach(DailyStreakGem.allCases) { gem in
                gemCell(gem, compact: compact)
            }
        }
        .padding(compact ? 12 : 16)
        .background {
            RoundedRectangle(cornerRadius: 24, style: .continuous)
                .fill(.black.opacity(0.38))
                .overlay {
                    RoundedRectangle(cornerRadius: 24, style: .continuous)
                        .strokeBorder(Color.white.opacity(0.12), lineWidth: 1)
                }
        }
    }

    private func gemCell(_ gem: DailyStreakGem, compact: Bool) -> some View {
        let filled = gem.rawValue <= filledCount
        let isMilestone = LevelProgressStore.dailyStampMilestones[gem.rawValue] != nil
        let isNewest = celebration != nil && gem.rawValue == celebration?.stampCount && filled
        let isCrystal = gem == .primordialCrystal

        return VStack(spacing: 6) {
            ZStack {
                RoundedRectangle(cornerRadius: isCrystal ? 16 : 14, style: .continuous)
                    .stroke(
                        filled
                            ? Color(red: 1.0, green: 0.86, blue: 0.45).opacity(0.55)
                            : Color.white.opacity(0.14),
                        style: StrokeStyle(lineWidth: filled ? 1.5 : 1, dash: filled ? [] : [4, 3])
                    )
                    .background {
                        RoundedRectangle(cornerRadius: isCrystal ? 16 : 14, style: .continuous)
                            .fill(Color.black.opacity(filled ? 0.45 : 0.22))
                    }

                Image(gem.assetName)
                    .resizable()
                    .scaledToFit()
                    .padding(isCrystal ? 4 : 6)
                    .opacity(filled ? 1 : 0.22)
                    .saturation(filled ? 1 : 0.15)
                    .scaleEffect(isNewest ? 1.06 : 1)

                if isMilestone {
                    Circle()
                        .fill(.yellow)
                        .frame(width: 9, height: 9)
                        .overlay {
                            Circle().stroke(.black.opacity(0.25), lineWidth: 0.5)
                        }
                        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topTrailing)
                        .padding(5)
                }
            }
            .frame(height: compact ? (isCrystal ? 52 : 46) : (isCrystal ? 64 : 56))
            .shadow(color: filled ? Color.orange.opacity(0.28) : .clear, radius: 8, y: 2)

            Text(L10n.trf("daily.stamp.day_label", gem.rawValue))
                .font(.system(size: 9, weight: .bold, design: .serif))
                .monospacedDigit()
                .foregroundStyle(filled ? .white.opacity(0.85) : .white.opacity(0.35))
                .lineLimit(1)
                .minimumScaleFactor(0.7)
        }
        .accessibilityLabel(
            filled
                ? L10n.trf("daily.stamp.day_label", gem.rawValue)
                : L10n.trf("daily.stamp.locked_gem", L10n.trf("daily.stamp.day_label", gem.rawValue))
        )
    }

    private var milestonesCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(L10n.tr("daily.stamp.rewards_title"))
                .font(.system(size: 13, weight: .bold, design: .serif))
                .foregroundStyle(.white.opacity(0.55))
                .padding(.horizontal, 4)

            VStack(alignment: .leading, spacing: 12) {
                milestoneRow(slot: 3, text: L10n.tr("daily.stamp.reward_3"))
                milestoneRow(slot: 5, text: L10n.tr("daily.stamp.reward_5"))
                milestoneRow(slot: 7, text: L10n.tr("daily.stamp.reward_7"))
                milestoneRow(slot: 10, text: L10n.tr("daily.stamp.reward_10"))

                Text(L10n.tr("daily.stamp.reset_hint"))
                    .font(.system(size: 12, weight: .medium, design: .serif))
                    .foregroundStyle(.white.opacity(0.45))
                    .padding(.top, 2)
            }
            .padding(16)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background {
                RoundedRectangle(cornerRadius: 24, style: .continuous)
                    .fill(.black.opacity(0.38))
                    .overlay {
                        RoundedRectangle(cornerRadius: 24, style: .continuous)
                            .strokeBorder(Color.white.opacity(0.12), lineWidth: 1)
                    }
            }
        }
    }

    private func milestoneRow(slot: Int, text: String) -> some View {
        let reached = filledCount >= slot
        let gem = DailyStreakGem.at(slot: slot)
        return HStack(spacing: 10) {
            if let gem {
                Image(gem.assetName)
                    .resizable()
                    .scaledToFit()
                    .frame(width: 28, height: 28)
                    .opacity(reached ? 1 : 0.35)
            } else {
                Image(systemName: reached ? "gift.fill" : "gift")
                    .foregroundStyle(reached ? .orange : .white.opacity(0.4))
            }
            Text(L10n.trf("daily.stamp.day_label", slot))
                .font(.system(size: 13, weight: .bold, design: .serif))
                .monospacedDigit()
                .foregroundStyle(.white.opacity(0.55))
                .frame(width: 72, alignment: .leading)
                .lineLimit(1)
                .minimumScaleFactor(0.75)
            Text(text)
                .font(.system(size: 14, weight: .semibold, design: .serif))
                .foregroundStyle(reached ? .white : .white.opacity(0.55))
                .fixedSize(horizontal: false, vertical: true)
            Spacer(minLength: 0)
            if reached {
                Image(systemName: "checkmark.circle.fill")
                    .foregroundStyle(.green)
            }
        }
    }

    private var rewardAlertTitle: String {
        guard let reward = celebration?.reward else { return "" }
        switch reward {
        case .crystalWeek:
            return L10n.tr("daily.stamp.perfect_title")
        case .bomb, .colorBlast, .extraMoves:
            return L10n.tr("daily.stamp.reward_title")
        }
    }

    private var rewardAlertMessage: String {
        guard let celebration, let reward = celebration.reward else { return "" }
        let dayLabel = L10n.trf("daily.stamp.day_label", celebration.stampCount)
        switch reward {
        case .crystalWeek:
            return L10n.trf("daily.stamp.perfect_body", reward.boosterSummary)
        case .bomb, .colorBlast, .extraMoves:
            return L10n.trf("daily.stamp.reward_body", dayLabel, reward.boosterSummary)
        }
    }

    private func runCelebration(_ event: DailyStampEvent) {
        withAnimation(.spring(response: 0.45, dampingFraction: 0.65)) {
            revealedCount = event.stampCount
        }
        GameFeedback.win()

        DispatchQueue.main.asyncAfter(deadline: .now() + 0.55) {
            if event.reward != nil {
                showRewardAlert = true
            } else {
                showComeBackAlert = true
            }
        }
    }
}
