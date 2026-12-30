import SwiftUI

struct SettingsView: View {
    @Bindable var language: AppLanguageStore
    @Bindable var gameCenter: GameCenterService
    @Bindable var progress: LevelProgressStore
    @Bindable private var notifications = DailyNotificationService.shared
    let onClose: () -> Void

    #if DEBUG
    @State private var showObstacleTipsPreview = false
    @State private var tipResetToast = false
    #endif

    var body: some View {
        GeometryReader { geo in
            let canvas = DuoCanvas.resolve(in: geo)
            let metrics = SettingsLayout.metrics(for: canvas.size)
            let placement = SettingsLayout.placement(
                for: canvas.size,
                verticalHinge: canvas.fold?.axis == .vertical,
                horizontalHinge: canvas.fold?.axis == .horizontal
            )
            Group {
                if let fold = canvas.fold, placement == .hingePanes {
                    foldBody(fold: fold, screen: metrics)
                } else if metrics.usesTwoColumns {
                    twoColumnBody(metrics: metrics)
                } else {
                    stackedBody(metrics: metrics)
                }
            }
            .frame(width: geo.size.width, height: geo.size.height)
        }
        #if DEBUG
        .sheet(isPresented: $showObstacleTipsPreview) {
            DebugObstacleTipsPreview()
        }
        .overlay(alignment: .bottom) {
            if tipResetToast {
                Text("Tip ostacoli resettati")
                    .font(.system(size: 14, weight: .bold, design: .serif))
                    .foregroundStyle(SettingsChrome.ivory)
                    .padding(.horizontal, 16)
                    .padding(.vertical, 10)
                    .background(SettingsChrome.night, in: Capsule())
                    .overlay {
                        Capsule().strokeBorder(SettingsChrome.gold, lineWidth: 1.5)
                    }
                    .padding(.bottom, 28)
                    .transition(.move(edge: .bottom).combined(with: .opacity))
            }
        }
        #endif
    }

    private func stackedBody(metrics: SettingsPoseMetrics) -> some View {
        VStack(spacing: 0) {
            header(metrics: metrics, showsTitle: true, showsDone: true)
                .frame(maxWidth: metrics.columnMaxWidth)
                .frame(maxWidth: .infinity)
                .padding(.horizontal, metrics.contentPadding)
                .padding(.top, metrics.compactChrome ? 8 : 12)
                .padding(.bottom, metrics.compactChrome ? 10 : 14)

            ScrollView(showsIndicators: false) {
                sections(.all, metrics: metrics)
                    .frame(maxWidth: metrics.columnMaxWidth, alignment: .leading)
                    .frame(maxWidth: .infinity)
                    .padding(.horizontal, metrics.contentPadding)
                    .padding(.bottom, metrics.scrollBottomInset)
            }
        }
    }

    private func twoColumnBody(metrics: SettingsPoseMetrics) -> some View {
        VStack(spacing: 0) {
            header(metrics: metrics, showsTitle: true, showsDone: true)
                .padding(.horizontal, metrics.contentPadding)
                .padding(.top, metrics.compactChrome ? 4 : 10)
                .padding(.bottom, metrics.compactChrome ? 8 : 12)

            HStack(alignment: .top, spacing: metrics.columnGap) {
                scrollingColumn(.leading, metrics: metrics)
                scrollingColumn(.trailing, metrics: metrics)
            }
            .padding(.horizontal, metrics.contentPadding)
        }
    }

    private func scrollingColumn(_ column: SettingsColumn, metrics: SettingsPoseMetrics) -> some View {
        ScrollView(showsIndicators: false) {
            sections(column, metrics: metrics)
                .padding(.bottom, metrics.scrollBottomInset)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
    }

    private func foldBody(fold: DuoFoldPanes, screen: SettingsPoseMetrics) -> some View {
        DuoPaneSplit(fold: fold) {
            let metrics = SettingsLayout.fitted(screen, to: fold.first.size)
            VStack(spacing: 0) {
                header(metrics: metrics, showsTitle: true, showsDone: fold.axis == .horizontal)
                    .padding(.horizontal, metrics.contentPadding)
                    .padding(.top, 12)
                    .padding(.bottom, 12)

                ScrollView(showsIndicators: false) {
                    sections(.leading, metrics: metrics)
                        .padding(.horizontal, metrics.contentPadding)
                        .padding(.bottom, metrics.scrollBottomInset)
                }
            }
        } second: {
            let metrics = SettingsLayout.fitted(screen, to: fold.second.size)
            VStack(spacing: 0) {
                if fold.axis == .vertical {
                    header(metrics: metrics, showsTitle: false, showsDone: true)
                        .padding(.horizontal, metrics.contentPadding)
                        .padding(.top, 16)
                        .padding(.bottom, 8)
                }
                ScrollView(showsIndicators: false) {
                    sections(.trailing, metrics: metrics)
                        .padding(.horizontal, metrics.contentPadding)
                        .padding(.top, fold.axis == .horizontal ? 12 : 0)
                        .padding(.bottom, metrics.scrollBottomInset)
                }
            }
        }
    }

    private func header(metrics: SettingsPoseMetrics, showsTitle: Bool, showsDone: Bool) -> some View {
        HStack(alignment: .center, spacing: 12) {
            if showsTitle {
                Text(L10n.tr("settings.title"))
                    .font(.system(size: metrics.headerTitleSize, weight: .black, design: .serif))
                    .foregroundStyle(SettingsChrome.ivory)
                    .shadow(color: SettingsChrome.gold.opacity(0.35), radius: 0, y: 1)
                    .fixedSize(horizontal: false, vertical: true)
            }
            Spacer(minLength: 8)
            if showsDone {
                Button(action: onClose) {
                    Text(L10n.tr("settings.done"))
                        .font(.system(size: 16, weight: .semibold, design: .serif))
                        .foregroundStyle(SettingsChrome.gold)
                        .padding(.horizontal, 16)
                        .frame(minHeight: 44)
                        .background(SettingsChrome.night, in: Capsule())
                        .overlay {
                            Capsule().strokeBorder(SettingsChrome.gold, lineWidth: 1.5)
                        }
                }
                .buttonStyle(PressedButtonStyle())
            }
        }
        .frame(minHeight: 44)
    }

    @ViewBuilder
    private func sections(_ column: SettingsColumn, metrics: SettingsPoseMetrics) -> some View {
        VStack(alignment: .leading, spacing: metrics.stackSpacing) {
            switch column {
            case .leading:
                audioSection(metrics)
                languageSection(metrics)
            case .trailing:
                notificationsSection(metrics)
                privacySection(metrics)
                gameCenterSection(metrics)
                #if DEBUG
                debugSection(metrics)
                #endif
            case .all:
                audioSection(metrics)
                languageSection(metrics)
                notificationsSection(metrics)
                privacySection(metrics)
                gameCenterSection(metrics)
                #if DEBUG
                debugSection(metrics)
                #endif
            }
        }
    }

    private func settingsPanel<Content: View>(
        title: String,
        metrics: SettingsPoseMetrics,
        @ViewBuilder content: @escaping () -> Content
    ) -> some View {
        VStack(alignment: .leading, spacing: metrics.compactChrome ? 8 : 10) {
            Text(title)
                .font(.system(size: 13, weight: .bold, design: .serif))
                .foregroundStyle(SettingsChrome.gold)
                .shadow(color: .black.opacity(0.82), radius: 1.5, y: 1)
                .shadow(color: SettingsChrome.night.opacity(0.9), radius: 3, y: 0)
                .padding(.horizontal, 4)

            StorybookPanel(compact: metrics.compactChrome, contentInsets: metrics.panelInsets) {
                VStack(alignment: .leading, spacing: metrics.compactChrome ? 12 : 14) {
                    content()
                }
            }
        }
    }

    private func audioSection(_ metrics: SettingsPoseMetrics) -> some View {
        settingsPanel(title: L10n.tr("settings.audio"), metrics: metrics) {
            goldToggle(
                L10n.tr("settings.audio.music"),
                hint: L10n.tr("settings.audio.music_hint"),
                isOn: $progress.isMusicEnabled
            )
            SettingsHairline()
            goldToggle(
                L10n.tr("settings.audio.sfx"),
                hint: L10n.tr("settings.audio.sfx_hint"),
                isOn: $progress.isSFXEnabled
            )
        }
    }

    private func notificationsSection(_ metrics: SettingsPoseMetrics) -> some View {
        settingsPanel(title: L10n.tr("settings.notifications"), metrics: metrics) {
            goldToggle(
                L10n.tr("settings.notifications.daily"),
                hint: L10n.tr("settings.notifications.daily_hint"),
                isOn: $notifications.isEnabled
            )
        }
    }

    private func languageSection(_ metrics: SettingsPoseMetrics) -> some View {
        settingsPanel(title: L10n.tr("settings.language"), metrics: metrics) {
            let options = Array(AppLanguagePreference.allCases)
            ForEach(Array(options.enumerated()), id: \.element.id) { index, option in
                if index > 0 {
                    SettingsHairline()
                }
                Button {
                    language.preference = option
                } label: {
                    HStack(alignment: .center, spacing: 12) {
                        Text(option.settingsTitle)
                            .font(.system(size: 16, weight: .bold, design: .serif))
                            .foregroundStyle(.white)
                            .fixedSize(horizontal: false, vertical: true)
                        Spacer(minLength: 12)
                        SettingsLanguageSeal()
                            .opacity(language.preference == option ? 1 : 0)
                    }
                    .frame(minHeight: 44)
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityAddTraits(language.preference == option ? .isSelected : [])
            }
        }
    }

    @ViewBuilder
    private func privacySection(_ metrics: SettingsPoseMetrics) -> some View {
        if AdConsentCoordinator.shared.isPrivacyOptionsRequired {
            settingsPanel(title: L10n.tr("settings.privacy"), metrics: metrics) {
                Button {
                    Task { await AdConsentCoordinator.shared.presentPrivacyOptions() }
                } label: {
                    HStack(alignment: .center, spacing: 12) {
                        VStack(alignment: .leading, spacing: 4) {
                            Text(L10n.tr("settings.privacy.options"))
                                .font(.system(size: 16, weight: .bold, design: .serif))
                                .foregroundStyle(.white)
                                .fixedSize(horizontal: false, vertical: true)
                            Text(L10n.tr("settings.privacy.hint"))
                                .font(.system(size: 12, weight: .medium, design: .serif))
                                .foregroundStyle(.white.opacity(0.72))
                                .fixedSize(horizontal: false, vertical: true)
                        }
                        Spacer(minLength: 8)
                        SettingsChevron(size: metrics.chevron)
                    }
                    .frame(minHeight: 44)
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
            }
        }
    }

    private func gameCenterSection(_ metrics: SettingsPoseMetrics) -> some View {
        settingsPanel(title: L10n.tr("settings.game_center"), metrics: metrics) {
            HStack(alignment: .top, spacing: 12) {
                StorybookIcon(name: StorybookIconAsset.gameCenter, size: metrics.rowIcon)
                    .padding(.top, 2)
                VStack(alignment: .leading, spacing: 4) {
                    Text(gameCenterStatusTitle)
                        .font(.system(size: 16, weight: .bold, design: .serif))
                        .foregroundStyle(.white)
                        .fixedSize(horizontal: false, vertical: true)
                        .frame(maxWidth: .infinity, alignment: .leading)
                    Text(gameCenterStatusSubtitle)
                        .font(.system(size: 12, weight: .medium, design: .serif))
                        .foregroundStyle(.white.opacity(0.72))
                        .multilineTextAlignment(.leading)
                        .fixedSize(horizontal: false, vertical: true)
                        .frame(maxWidth: .infinity, alignment: .leading)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)

            SettingsHairline()

            Button {
                if gameCenter.isAuthenticated {
                    gameCenter.presentDashboard()
                } else {
                    gameCenter.start()
                }
            } label: {
                iconRow(
                    icon: StorybookIconAsset.gameCenter,
                    title: gameCenter.isAuthenticated
                        ? L10n.tr("settings.game_center.open")
                        : L10n.tr("settings.game_center.signin"),
                    metrics: metrics
                )
            }
            .buttonStyle(.plain)

            if gameCenter.isAuthenticated {
                SettingsHairline()
                Button {
                    gameCenter.presentLeaderboards()
                } label: {
                    actionRow(
                        title: L10n.tr("settings.game_center.leaderboards"),
                        metrics: metrics
                    )
                }
                .buttonStyle(.plain)
            }
        }
    }

    private func goldToggle(_ title: String, hint: String, isOn: Binding<Bool>) -> some View {
        Toggle(isOn: isOn) {
            VStack(alignment: .leading, spacing: 4) {
                Text(title)
                    .font(.system(size: 16, weight: .bold, design: .serif))
                    .foregroundStyle(.white)
                    .fixedSize(horizontal: false, vertical: true)
                Text(hint)
                    .font(.system(size: 12, weight: .medium, design: .serif))
                    .foregroundStyle(.white.opacity(0.72))
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .toggleStyle(SettingsGoldToggleStyle())
    }

    private func iconRow(icon: String, title: String, metrics: SettingsPoseMetrics) -> some View {
        HStack(alignment: .center, spacing: 12) {
            StorybookIcon(name: icon, size: metrics.rowIcon)
            Text(title)
                .font(.system(size: 16, weight: .bold, design: .serif))
                .foregroundStyle(.white)
                .fixedSize(horizontal: false, vertical: true)
            Spacer(minLength: 8)
            SettingsChevron(size: metrics.chevron)
        }
        .frame(minHeight: 44)
        .contentShape(Rectangle())
    }

    private func actionRow(title: String, subtitle: String? = nil, metrics: SettingsPoseMetrics) -> some View {
        HStack(alignment: .center, spacing: 12) {
            VStack(alignment: .leading, spacing: 4) {
                Text(title)
                    .font(.system(size: 16, weight: .bold, design: .serif))
                    .foregroundStyle(.white)
                    .fixedSize(horizontal: false, vertical: true)
                if let subtitle {
                    Text(subtitle)
                        .font(.system(size: 12, weight: .medium, design: .serif))
                        .foregroundStyle(.white.opacity(0.72))
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
            Spacer(minLength: 8)
            SettingsChevron(size: metrics.chevron)
        }
        .frame(minHeight: 44)
        .contentShape(Rectangle())
    }

    private var gameCenterStatusTitle: String {
        if gameCenter.isAuthenticating {
            return L10n.tr("settings.game_center.connecting")
        }
        if gameCenter.isAuthenticated {
            return L10n.tr("settings.game_center.connected")
        }
        return L10n.tr("settings.game_center.disconnected")
    }

    private var gameCenterStatusSubtitle: String {
        if let name = gameCenter.displayName, gameCenter.isAuthenticated {
            return name
        }
        if let error = gameCenter.lastErrorMessage, !gameCenter.isAuthenticated {
            return error
        }
        return L10n.tr("settings.game_center.hint")
    }

    #if DEBUG
    private func debugSection(_ metrics: SettingsPoseMetrics) -> some View {
        settingsPanel(title: "DEBUG", metrics: metrics) {
            goldToggle(
                "Sblocca tutto",
                hint: "Contenuti sbloccati + vite/aiuti illimitati (non consumano). Solo Debug — assente in Release. Installazione pulita: spento.",
                isOn: Binding(
                    get: { progress.debugUnlockAllContent },
                    set: { progress.debugUnlockAllContent = $0 }
                )
            )

            SettingsHairline()
            debugCloudSyncStatus

            SettingsHairline()
            Button {
                showObstacleTipsPreview = true
            } label: {
                actionRow(
                    title: "Anteprima tip ostacoli",
                    subtitle: "Scorri tutti i popup (Primordial + Mare d’Ombra).",
                    metrics: metrics
                )
            }
            .buttonStyle(.plain)

            SettingsHairline()
            Button {
                progress.clearSeenObstacleTips()
                withAnimation(.spring(response: 0.35, dampingFraction: 0.85)) {
                    tipResetToast = true
                }
                Task {
                    try? await Task.sleep(for: .seconds(1.6))
                    withAnimation { tipResetToast = false }
                }
            } label: {
                actionRow(
                    title: "Reset tip ostacoli",
                    subtitle: "Li rifà apparire in partita al prossimo ostacolo nuovo.",
                    metrics: metrics
                )
            }
            .buttonStyle(.plain)

            SettingsHairline()
            Button {
                AppReviewPromptStore.shared.debugReset()
                AppReviewPromptStore.shared.debugForceEligibleSoon()
            } label: {
                actionRow(
                    title: "Reset prompt recensione",
                    subtitle: "Alla prossima vittoria può ricomparire il popup (min. 3 win).",
                    metrics: metrics
                )
            }
            .buttonStyle(.plain)
        }
    }

    private var debugCloudSyncStatus: some View {
        let lines = ProgressCloudSync.shared.debugStatusLines
        return VStack(alignment: .leading, spacing: 8) {
            Text("Stato sync iCloud")
                .font(.system(size: 16, weight: .bold, design: .serif))
                .foregroundStyle(.white)
                .fixedSize(horizontal: false, vertical: true)
            ForEach(lines, id: \.self) { line in
                Text(line)
                    .font(.system(size: 12, weight: .medium, design: .serif))
                    .foregroundStyle(.white.opacity(0.72))
                    .fixedSize(horizontal: false, vertical: true)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .textSelection(.enabled)
            }
            Text("Solo Debug. Serve a leggere il restore dopo disinstalla/reinstalla, senza Sblocca tutto.")
                .font(.system(size: 12, weight: .medium, design: .serif))
                .foregroundStyle(.white.opacity(0.72))
                .fixedSize(horizontal: false, vertical: true)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .onAppear {
            ProgressCloudSync.shared.syncOnActive()
            ProgressCloudSync.shared.refreshDiagnostics()
        }
    }
    #endif
}

private enum SettingsColumn {
    case leading
    case trailing
    case all
}

private struct SettingsHairline: View {
    var body: some View {
        Rectangle()
            .fill(SettingsChrome.gold.opacity(0.35))
            .frame(height: 1)
            .accessibilityHidden(true)
    }
}

/// Crops IconSealCheck to its painted seal so the mark reads at about 30pt without growing the row.
private struct SettingsLanguageSeal: View {
    var body: some View {
        Image(StorybookIconAsset.sealCheck)
            .renderingMode(.original)
            .resizable()
            .interpolation(.high)
            .scaledToFit()
            .frame(width: SettingsLayout.languageSealDrawnSide, height: SettingsLayout.languageSealDrawnSide)
            .frame(
                width: SettingsLayout.languageSealVisibleSide,
                height: SettingsLayout.languageSealVisibleSide
            )
            .clipped()
            .accessibilityHidden(true)
    }
}

private struct SettingsChevron: View {
    var size: CGFloat

    var body: some View {
        StorybookIcon(name: StorybookIconAsset.chevron, size: size)
            .scaleEffect(x: -1, y: 1)
            .accessibilityHidden(true)
    }
}

private struct SettingsGoldToggleStyle: ToggleStyle {
    func makeBody(configuration: Configuration) -> some View {
        Button {
            configuration.isOn.toggle()
        } label: {
            HStack(alignment: .center, spacing: 12) {
                configuration.label
                    .frame(maxWidth: .infinity, alignment: .leading)
                SettingsGoldSwitch(isOn: configuration.isOn)
            }
            .frame(minHeight: 44)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityRemoveTraits(.isButton)
        .accessibilityAddTraits(.isToggle)
    }
}

private struct SettingsGoldSwitch: View {
    var isOn: Bool
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        ZStack {
            Capsule()
                .fill(isOn ? SettingsChrome.gold : SettingsChrome.night)
            if !isOn {
                Capsule()
                    .strokeBorder(SettingsChrome.gold, lineWidth: 1.5)
            }
        }
        .overlay(alignment: isOn ? .trailing : .leading) {
            Circle()
                .fill(isOn ? SettingsChrome.ivory : SettingsChrome.gold)
                .frame(width: 24, height: 24)
                .padding(.horizontal, 4)
                .shadow(color: .black.opacity(0.28), radius: 1, y: 1)
        }
        .frame(width: 56, height: 32)
        .animation(reduceMotion ? nil : .easeInOut(duration: 0.16), value: isOn)
        .accessibilityHidden(true)
    }
}
