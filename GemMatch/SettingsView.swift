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
            Group {
                if let fold = canvas.fold {
                    foldBody(fold: fold)
                } else {
                    VStack(spacing: 0) {
                        settingsHeader(canvas: canvas)

                        ScrollView {
                            Group {
                                if canvas.isRegularWidth {
                                    HStack(alignment: .top, spacing: 22) {
                                        VStack(alignment: .leading, spacing: 22) {
                                            audioSection
                                            languageSection
                                        }
                                        VStack(alignment: .leading, spacing: 22) {
                                            notificationsSection
                                            privacySection
                                            gameCenterSection
                                            #if DEBUG
                                            debugSection
                                            #endif
                                        }
                                    }
                                } else {
                                    VStack(alignment: .leading, spacing: 22) {
                                        audioSection
                                        languageSection
                                        notificationsSection
                                        privacySection
                                        gameCenterSection
                                        #if DEBUG
                                        debugSection
                                        #endif
                                    }
                                }
                            }
                            .padding(.horizontal, canvas.isRegularWidth ? 28 : 20)
                            .padding(.bottom, 28)
                        }
                    }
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
                    .font(.system(size: 14, weight: .bold, design: .rounded))
                    .foregroundStyle(.white)
                    .padding(.horizontal, 16)
                    .padding(.vertical, 10)
                    .background(.black.opacity(0.75), in: Capsule())
                    .padding(.bottom, 28)
                    .transition(.move(edge: .bottom).combined(with: .opacity))
            }
        }
        #endif
    }

    private func settingsHeader(canvas: DuoCanvas) -> some View {
        HStack {
            Text(L10n.tr("settings.title"))
                .font(.system(size: 28, weight: .black, design: .rounded))
                .foregroundStyle(.white)
            Spacer()
            Button(L10n.tr("settings.done"), action: onClose)
                .font(.system(size: 16, weight: .semibold, design: .rounded))
                .foregroundStyle(.white.opacity(0.7))
                .buttonStyle(PressedButtonStyle())
        }
        .padding(.leading, canvas.isRegularWidth ? 28 : 20)
        .padding(.trailing, canvas.isRegularWidth ? 36 : 20)
        .padding(.top, 12)
        .padding(.bottom, 20)
    }

    private func foldBody(fold: DuoFoldPanes) -> some View {
        DuoPaneSplit(fold: fold) {
            VStack(spacing: 0) {
                HStack {
                    Text(L10n.tr("settings.title"))
                        .font(.system(size: 28, weight: .black, design: .rounded))
                        .foregroundStyle(.white)
                    Spacer()
                    if fold.axis == .horizontal {
                        Button(L10n.tr("settings.done"), action: onClose)
                            .font(.system(size: 16, weight: .semibold, design: .rounded))
                            .foregroundStyle(.white.opacity(0.7))
                            .buttonStyle(PressedButtonStyle())
                    }
                }
                .padding(.horizontal, 16)
                .padding(.top, 12)
                .padding(.bottom, 12)

                ScrollView {
                    VStack(alignment: .leading, spacing: 22) {
                        audioSection
                        languageSection
                    }
                    .padding(.horizontal, 16)
                    .padding(.bottom, 16)
                }
            }
        } second: {
            VStack(spacing: 0) {
                if fold.axis == .vertical {
                    HStack {
                        Spacer()
                        Button(L10n.tr("settings.done"), action: onClose)
                            .font(.system(size: 16, weight: .semibold, design: .rounded))
                            .foregroundStyle(.white.opacity(0.7))
                            .buttonStyle(PressedButtonStyle())
                    }
                    .padding(.horizontal, 16)
                    .padding(.top, 16)
                    .padding(.bottom, 8)
                }
                ScrollView {
                    VStack(alignment: .leading, spacing: 22) {
                        notificationsSection
                        privacySection
                        gameCenterSection
                        #if DEBUG
                        debugSection
                        #endif
                    }
                    .padding(.horizontal, 16)
                    .padding(.top, fold.axis == .horizontal ? 12 : 0)
                    .padding(.bottom, 16)
                }
            }
        }
    }

    private var audioSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(L10n.tr("settings.audio"))
                .font(.system(size: 13, weight: .bold, design: .rounded))
                .foregroundStyle(.white.opacity(0.55))
                .padding(.horizontal, 4)

            Toggle(isOn: $progress.isMusicEnabled) {
                VStack(alignment: .leading, spacing: 4) {
                    Text(L10n.tr("settings.audio.music"))
                        .font(.system(size: 16, weight: .bold, design: .rounded))
                        .foregroundStyle(.white)
                    Text(L10n.tr("settings.audio.music_hint"))
                        .font(.system(size: 12, weight: .medium, design: .rounded))
                        .foregroundStyle(.white.opacity(0.55))
                }
            }
            .tint(.orange)
            .padding(.horizontal, 16)
            .padding(.vertical, 14)
            .background(.white.opacity(0.08), in: RoundedRectangle(cornerRadius: 14, style: .continuous))

            Toggle(isOn: $progress.isSFXEnabled) {
                VStack(alignment: .leading, spacing: 4) {
                    Text(L10n.tr("settings.audio.sfx"))
                        .font(.system(size: 16, weight: .bold, design: .rounded))
                        .foregroundStyle(.white)
                    Text(L10n.tr("settings.audio.sfx_hint"))
                        .font(.system(size: 12, weight: .medium, design: .rounded))
                        .foregroundStyle(.white.opacity(0.55))
                }
            }
            .tint(.orange)
            .padding(.horizontal, 16)
            .padding(.vertical, 14)
            .background(.white.opacity(0.08), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
        }
    }

    private var notificationsSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(L10n.tr("settings.notifications"))
                .font(.system(size: 13, weight: .bold, design: .rounded))
                .foregroundStyle(.white.opacity(0.55))
                .padding(.horizontal, 4)

            Toggle(isOn: $notifications.isEnabled) {
                VStack(alignment: .leading, spacing: 4) {
                    Text(L10n.tr("settings.notifications.daily"))
                        .font(.system(size: 16, weight: .bold, design: .rounded))
                        .foregroundStyle(.white)
                    Text(L10n.tr("settings.notifications.daily_hint"))
                        .font(.system(size: 12, weight: .medium, design: .rounded))
                        .foregroundStyle(.white.opacity(0.55))
                }
            }
            .tint(.orange)
            .padding(.horizontal, 16)
            .padding(.vertical, 14)
            .background(.white.opacity(0.08), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
        }
    }

    #if DEBUG
    private var debugSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("DEBUG")
                .font(.system(size: 13, weight: .bold, design: .rounded))
                .foregroundStyle(.orange.opacity(0.9))
                .padding(.horizontal, 4)

            Toggle(isOn: Binding(
                get: { progress.debugUnlockAllContent },
                set: { progress.debugUnlockAllContent = $0 }
            )) {
                VStack(alignment: .leading, spacing: 4) {
                    Text("Sblocca tutto")
                        .font(.system(size: 16, weight: .bold, design: .rounded))
                        .foregroundStyle(.white)
                    Text("Contenuti sbloccati + vite/aiuti illimitati (non consumano). Solo Debug — assente in Release. Installazione pulita: spento.")
                        .font(.system(size: 12, weight: .medium, design: .rounded))
                        .foregroundStyle(.white.opacity(0.55))
                }
            }
            .tint(.orange)
            .padding(.horizontal, 16)
            .padding(.vertical, 14)
            .background(.white.opacity(0.08), in: RoundedRectangle(cornerRadius: 14, style: .continuous))

            debugCloudSyncStatus

            Button {
                showObstacleTipsPreview = true
            } label: {
                debugRow(
                    title: "Anteprima tip ostacoli",
                    subtitle: "Scorri tutti i popup (Primordial + Mare d’Ombra).",
                    systemImage: "square.stack.3d.up.fill"
                )
            }
            .buttonStyle(.plain)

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
                debugRow(
                    title: "Reset tip ostacoli",
                    subtitle: "Li rifà apparire in partita al prossimo ostacolo nuovo.",
                    systemImage: "arrow.counterclockwise"
                )
            }
            .buttonStyle(.plain)

            Button {
                AppReviewPromptStore.shared.debugReset()
                AppReviewPromptStore.shared.debugForceEligibleSoon()
            } label: {
                debugRow(
                    title: "Reset prompt recensione",
                    subtitle: "Alla prossima vittoria può ricomparire il popup (min. 3 win).",
                    systemImage: "star.bubble"
                )
            }
            .buttonStyle(.plain)
        }
    }

    private var debugCloudSyncStatus: some View {
        let lines = ProgressCloudSync.shared.debugStatusLines
        return VStack(alignment: .leading, spacing: 8) {
            Text("Stato sync iCloud")
                .font(.system(size: 16, weight: .bold, design: .rounded))
                .foregroundStyle(.white)
            ForEach(lines, id: \.self) { line in
                Text(line)
                    .font(.system(size: 12, weight: .medium, design: .rounded))
                    .foregroundStyle(.white.opacity(0.7))
                    .textSelection(.enabled)
            }
            Text("Solo Debug. Serve a leggere il restore dopo disinstalla/reinstalla, senza Sblocca tutto.")
                .font(.system(size: 12, weight: .medium, design: .rounded))
                .foregroundStyle(.white.opacity(0.55))
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 14)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(.white.opacity(0.08), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
        .onAppear {
            ProgressCloudSync.shared.syncOnActive()
            ProgressCloudSync.shared.refreshDiagnostics()
        }
    }

    private func debugRow(title: String, subtitle: String, systemImage: String) -> some View {
        HStack(spacing: 12) {
            Image(systemName: systemImage)
                .font(.system(size: 18, weight: .semibold))
                .foregroundStyle(.orange)
                .frame(width: 28)
            VStack(alignment: .leading, spacing: 4) {
                Text(title)
                    .font(.system(size: 16, weight: .bold, design: .rounded))
                    .foregroundStyle(.white)
                Text(subtitle)
                    .font(.system(size: 12, weight: .medium, design: .rounded))
                    .foregroundStyle(.white.opacity(0.55))
            }
            Spacer(minLength: 0)
            Image(systemName: "chevron.right")
                .font(.system(size: 13, weight: .bold))
                .foregroundStyle(.white.opacity(0.35))
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 14)
        .background(.white.opacity(0.08), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
    }
    #endif

    private var languageSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(L10n.tr("settings.language"))
                .font(.system(size: 13, weight: .bold, design: .rounded))
                .foregroundStyle(.white.opacity(0.55))
                .padding(.horizontal, 4)

            ForEach(AppLanguagePreference.allCases) { option in
                Button {
                    language.preference = option
                } label: {
                    HStack {
                        Text(option.settingsTitle)
                            .font(.system(size: 16, weight: .bold, design: .rounded))
                            .foregroundStyle(.white)
                        Spacer()
                        if language.preference == option {
                            Image(systemName: "checkmark.circle.fill")
                                .foregroundStyle(.orange)
                        }
                    }
                    .padding(.horizontal, 16)
                    .padding(.vertical, 14)
                    .background(
                        .white.opacity(language.preference == option ? 0.14 : 0.08),
                        in: RoundedRectangle(cornerRadius: 14, style: .continuous)
                    )
                }
                .buttonStyle(.plain)
            }
        }
    }

    @ViewBuilder
    private var privacySection: some View {
        if AdConsentCoordinator.shared.isPrivacyOptionsRequired {
            VStack(alignment: .leading, spacing: 12) {
                Text(L10n.tr("settings.privacy"))
                    .font(.system(size: 13, weight: .bold, design: .rounded))
                    .foregroundStyle(.white.opacity(0.55))
                    .padding(.horizontal, 4)

                Button {
                    Task { await AdConsentCoordinator.shared.presentPrivacyOptions() }
                } label: {
                    HStack {
                        VStack(alignment: .leading, spacing: 4) {
                            Text(L10n.tr("settings.privacy.options"))
                                .font(.system(size: 16, weight: .bold, design: .rounded))
                                .foregroundStyle(.white)
                            Text(L10n.tr("settings.privacy.hint"))
                                .font(.system(size: 12, weight: .medium, design: .rounded))
                                .foregroundStyle(.white.opacity(0.55))
                        }
                        Spacer()
                        Image(systemName: "chevron.right")
                            .font(.system(size: 13, weight: .bold))
                            .foregroundStyle(.white.opacity(0.45))
                    }
                    .padding(.horizontal, 16)
                    .padding(.vertical, 14)
                    .background(.white.opacity(0.08), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                }
                .buttonStyle(.plain)
            }
        }
    }

    private var gameCenterSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(L10n.tr("settings.game_center"))
                .font(.system(size: 13, weight: .bold, design: .rounded))
                .foregroundStyle(.white.opacity(0.55))
                .padding(.horizontal, 4)

            HStack(spacing: 12) {
                Image(systemName: gameCenter.isAuthenticated ? "person.crop.circle.badge.checkmark" : "person.crop.circle.badge.exclamationmark")
                    .font(.system(size: 22, weight: .semibold))
                    .foregroundStyle(gameCenter.isAuthenticated ? Color.green : Color.orange)

                VStack(alignment: .leading, spacing: 2) {
                    Text(gameCenterStatusTitle)
                        .font(.system(size: 16, weight: .bold, design: .rounded))
                        .foregroundStyle(.white)
                    Text(gameCenterStatusSubtitle)
                        .font(.system(size: 12, weight: .medium, design: .rounded))
                        .foregroundStyle(.white.opacity(0.55))
                        .lineLimit(2)
                }
                Spacer()
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 14)
            .background(.white.opacity(0.08), in: RoundedRectangle(cornerRadius: 14, style: .continuous))

            Button {
                if gameCenter.isAuthenticated {
                    gameCenter.presentDashboard()
                } else {
                    gameCenter.start()
                }
            } label: {
                HStack {
                    StorybookIcon(name: StorybookIconAsset.gameCenter, size: StorybookIconMetrics.settingsRow)
                    Text(gameCenter.isAuthenticated ? L10n.tr("settings.game_center.open") : L10n.tr("settings.game_center.signin"))
                        .font(.system(size: 16, weight: .bold, design: .rounded))
                    Spacer()
                }
                .foregroundStyle(.white)
                .padding(.horizontal, 16)
                .padding(.vertical, 14)
                .background(.white.opacity(0.12), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
            }
            .buttonStyle(.plain)

            if gameCenter.isAuthenticated {
                Button {
                    gameCenter.presentLeaderboards()
                } label: {
                    HStack {
                        Image(systemName: "list.number")
                        Text(L10n.tr("settings.game_center.leaderboards"))
                            .font(.system(size: 16, weight: .bold, design: .rounded))
                        Spacer()
                    }
                    .foregroundStyle(.white)
                    .padding(.horizontal, 16)
                    .padding(.vertical, 14)
                    .background(.white.opacity(0.12), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                }
                .buttonStyle(.plain)
            }
        }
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
}
