import SwiftUI

private enum AppScreen: Equatable {
    case menu
    case daily
    case dailyStamps(celebration: DailyStampEvent?)
    case adventures
    case library
    case libraryBook(adventureID: String)
    case chapters
    case story(chapterID: Int, mode: StoryMode)
    case levels(chapterID: Int)
    case shop
    case settings
    case playing
    case tutorial

    enum StoryMode: Equatable {
        case intro
        case outro
    }
}

struct ContentView: View {
    @State private var progress = LevelProgressStore()
    @State private var activeGame: Match3Game?
    @State private var screen: AppScreen = Self.launchScreen
    @State private var returnScreenAfterTutorial: AppScreen = .menu
    @State private var activeChapterID: Int = 1
    @State private var selectedAdventureID: String = AdventureID.primordial
    @State private var showNoLivesAlert = false
    @State private var showAbandonedLifeAlert = false
    @State private var playReturnScreen: AppScreen = .menu
    @State private var pendingDailyStampCelebration: DailyStampEvent?
    @Environment(\.scenePhase) private var scenePhase
    @Environment(AppLanguageStore.self) private var language
    @Environment(GameCenterService.self) private var gameCenter

    var body: some View {
        ZStack {
            background

            Group {
                switch screen {
            case .menu:
                HomeMenuView(
                    progress: progress,
                    onContinue: {
                        openContinue()
                    },
                    onLevels: {
                        withAnimation(.easeInOut(duration: 0.25)) {
                            screen = .adventures
                        }
                    },
                    onDaily: {
                        withAnimation(.easeInOut(duration: 0.25)) {
                            screen = .daily
                        }
                    },
                    onShop: {
                        withAnimation(.easeInOut(duration: 0.25)) {
                            screen = .shop
                        }
                    },
                    onTutorial: {
                        openTutorial(returningTo: .menu)
                    },
                    onSettings: {
                        withAnimation(.easeInOut(duration: 0.25)) {
                            screen = .settings
                        }
                    },
                    onGameCenter: {
                        gameCenter.presentDashboard()
                    },
                    onNoLives: {
                        showNoLivesAlert = true
                    }
                )
                .transition(.opacity)

            case .daily:
                DailyChallengeView(
                    progress: progress,
                    onBack: {
                        withAnimation(.easeInOut(duration: 0.25)) {
                            screen = .menu
                        }
                    },
                    onPlay: { level in
                        start(level: level, returningTo: .daily)
                    },
                    onOpenStamps: {
                        progress.refreshDailyStampStreak()
                        withAnimation(.easeInOut(duration: 0.25)) {
                            screen = .dailyStamps(celebration: nil)
                        }
                    },
                    onNoLives: {
                        showNoLivesAlert = true
                    }
                )
                .transition(.asymmetric(
                    insertion: .move(edge: .trailing).combined(with: .opacity),
                    removal: .opacity
                ))

            case .dailyStamps(let celebration):
                DailyStampCardView(
                    progress: progress,
                    celebration: celebration,
                    onDone: {
                        withAnimation(.easeInOut(duration: 0.25)) {
                            screen = .daily
                        }
                    }
                )
                .transition(.asymmetric(
                    insertion: .move(edge: .trailing).combined(with: .opacity),
                    removal: .opacity
                ))

            case .adventures:
                AdventureMapView(
                    progress: progress,
                    onBack: {
                        withAnimation(.easeInOut(duration: 0.25)) {
                            screen = .menu
                        }
                    },
                    onOpenAdventure: { adventure in
                        progress.selectAdventure(adventure.id)
                        selectedAdventureID = adventure.id
                        withAnimation(.easeInOut(duration: 0.25)) {
                            screen = .chapters
                        }
                    },
                    onOpenLibrary: {
                        withAnimation(.easeInOut(duration: 0.25)) {
                            screen = .library
                        }
                    }
                )
                .transition(.asymmetric(
                    insertion: .move(edge: .trailing).combined(with: .opacity),
                    removal: .opacity
                ))

            case .library:
                StoryLibraryView(
                    progress: progress,
                    onBack: {
                        withAnimation(.easeInOut(duration: 0.25)) {
                            screen = .adventures
                        }
                    },
                    onOpenBook: { adventureID in
                        withAnimation(.easeInOut(duration: 0.25)) {
                            screen = .libraryBook(adventureID: adventureID)
                        }
                    }
                )
                .transition(.asymmetric(
                    insertion: .move(edge: .trailing).combined(with: .opacity),
                    removal: .opacity
                ))

            case .libraryBook(let adventureID):
                StoryBookReaderView(
                    progress: progress,
                    adventureID: adventureID,
                    onBack: {
                        withAnimation(.easeInOut(duration: 0.25)) {
                            screen = .library
                        }
                    }
                )
                .transition(.asymmetric(
                    insertion: .move(edge: .trailing).combined(with: .opacity),
                    removal: .opacity
                ))

            case .chapters:
                ChapterMapView(
                    progress: progress,
                    adventureTitle: selectedAdventure?.displayTitle ?? L10n.tr("adventure.primordial.title"),
                    adventureID: selectedAdventureID,
                    isAdventureAvailable: progress.isAdventurePlayable(id: selectedAdventureID),
                    onBack: {
                        withAnimation(.easeInOut(duration: 0.25)) {
                            screen = .adventures
                        }
                    },
                    onOpenChapter: { chapter in
                        openChapter(chapter)
                    }
                )
                .transition(.asymmetric(
                    insertion: .move(edge: .trailing).combined(with: .opacity),
                    removal: .opacity
                ))

            case .story(let chapterID, let mode):
                if let chapter = LevelCatalog.chapter(id: chapterID, adventureID: selectedAdventureID) {
                    ChapterStoryView(
                        chapter: chapter,
                        mode: mode == .intro ? .intro : .outro,
                        onContinue: {
                            if mode == .intro {
                                progress.markIntroSeen(chapterID)
                                withAnimation(.easeInOut(duration: 0.25)) {
                                    screen = .levels(chapterID: chapterID)
                                }
                            } else {
                                progress.markOutroSeen(chapterID)
                                withAnimation(.easeInOut(duration: 0.25)) {
                                    screen = .chapters
                                }
                            }
                        },
                        onSkipToMap: {
                            if mode == .intro {
                                progress.markIntroSeen(chapterID)
                                withAnimation(.easeInOut(duration: 0.25)) {
                                    screen = .levels(chapterID: chapterID)
                                }
                            } else {
                                progress.markOutroSeen(chapterID)
                                withAnimation(.easeInOut(duration: 0.25)) {
                                    screen = .chapters
                                }
                            }
                        }
                    )
                    .transition(.opacity)
                }

            case .levels(let chapterID):
                if let chapter = LevelCatalog.chapter(id: chapterID, adventureID: selectedAdventureID) {
                    LevelMapView(
                        progress: progress,
                        chapter: chapter,
                        onBack: {
                            withAnimation(.easeInOut(duration: 0.25)) {
                                screen = .chapters
                            }
                        },
                        onShowStory: {
                            withAnimation(.easeInOut(duration: 0.25)) {
                                screen = .story(chapterID: chapterID, mode: .intro)
                            }
                        },
                        onNoLives: {
                            showNoLivesAlert = true
                        },
                        onPlay: { level in
                            start(level: level, returningTo: .levels(chapterID: chapterID))
                        }
                    )
                    .transition(.asymmetric(
                        insertion: .move(edge: .trailing).combined(with: .opacity),
                        removal: .opacity
                    ))
                }

            case .shop:
                ShopView(progress: progress, store: StoreKitService.shared) {
                    withAnimation(.easeInOut(duration: 0.25)) {
                        screen = .menu
                    }
                }
                .transition(.asymmetric(
                    insertion: .move(edge: .trailing).combined(with: .opacity),
                    removal: .move(edge: .trailing).combined(with: .opacity)
                ))

            case .settings:
                SettingsView(language: language, gameCenter: gameCenter, progress: progress) {
                    withAnimation(.easeInOut(duration: 0.25)) {
                        screen = .menu
                    }
                }
                .transition(.asymmetric(
                    insertion: .move(edge: .trailing).combined(with: .opacity),
                    removal: .move(edge: .trailing).combined(with: .opacity)
                ))

            case .playing:
                if let activeGame {
                    GamePlayView(
                        game: activeGame,
                        progress: progress,
                        onBack: {
                            withAnimation(.easeInOut(duration: 0.25)) {
                                if playReturnScreen == .daily, let celebration = pendingDailyStampCelebration {
                                    pendingDailyStampCelebration = nil
                                    screen = .dailyStamps(celebration: celebration)
                                } else {
                                    screen = playReturnScreen
                                }
                            }
                        },
                        onCleared: { levelID, stars in
                            if activeGame.level.adventureId == AdventureID.daily {
                                progress.markDailyCleared(stars: stars)
                                if let stampEvent = progress.registerDailyStampIfNeeded() {
                                    pendingDailyStampCelebration = stampEvent
                                }
                                return
                            }
                            let result = progress.markCleared(levelID, stars: stars)
                            gameCenter.syncProgress(
                                from: progress,
                                newlyCompletedChapterID: result.chapterJustCompleted?.id,
                                adventureID: activeGame.level.adventureId
                            )
                            if let chapter = result.chapterJustCompleted {
                                DispatchQueue.main.asyncAfter(deadline: .now() + 0.9) {
                                    withAnimation(.easeInOut(duration: 0.3)) {
                                        screen = .story(chapterID: chapter.id, mode: .outro)
                                    }
                                }
                            }
                        },
                        onNoLives: {
                            showNoLivesAlert = true
                        }
                    )
                    .environment(\.boardTheme, BoardTheme.forAdventure(activeGame.level.adventureId))
                    .transition(.asymmetric(
                        insertion: .move(edge: .trailing).combined(with: .opacity),
                        removal: .move(edge: .trailing).combined(with: .opacity)
                    ))
                }

            case .tutorial:
                TutorialView {
                    progress.completeTutorial()
                    withAnimation(.easeInOut(duration: 0.25)) {
                        screen = returnScreenAfterTutorial
                    }
                }
                .transition(.opacity.combined(with: .scale(scale: 0.98)))
            }
            }
            .id("\(language.preference.rawValue)-\(language.languageCode)")
            .environment(\.locale, language.locale)
            .duoColumn(duoColumnStyle)
        }
        .onAppear {
            StoreKitService.shared.attach(progress: progress)
            ProgressCloudSync.shared.start(progress: progress, language: language)
            progress.refreshLives()
            progress.refreshDailyStampStreak()
            // Fullscreen ads (and other presented VCs) can re-fire onAppear without a process kill.
            // Only charge an abandoned attempt on a real relaunch (not while a level is open).
            if screen != .playing, activeGame == nil {
                if progress.settleAbandonedAttemptIfNeeded() {
                    showAbandonedLifeAlert = true
                }
            }
            DailyNotificationService.shared.rescheduleIfNeeded()
            if !progress.hasSeenTutorial {
                openTutorial(returningTo: .menu)
            }
            #if DEBUG
            if ProcessInfo.processInfo.arguments.contains("-gmPlay"), activeGame == nil,
               let level = LevelCatalog.level(id: 1, adventureID: AdventureID.primordial) {
                start(level: level, returningTo: .menu)
            }
            #endif
            if gameCenter.isAuthenticated {
                gameCenter.syncProgress(from: progress)
            }
            syncMusicForCurrentScreen()
        }
        .onChange(of: screen) { _, _ in
            syncMusicForCurrentScreen()
        }
        .onChange(of: gameCenter.isAuthenticated) { _, authenticated in
            if authenticated {
                gameCenter.syncProgress(from: progress)
            }
        }
        .onChange(of: language.preference) { _, _ in
            DailyNotificationService.shared.rescheduleIfNeeded()
        }
        .onChange(of: scenePhase) { _, phase in
            HubMusicPlayer.shared.handleScenePhase(phase)
            if phase == .active {
                progress.refreshLives()
                ProgressCloudSync.shared.syncOnActive()
                DailyNotificationService.shared.rescheduleIfNeeded()
            } else if phase == .inactive || phase == .background {
                ProgressCloudSync.shared.flush()
            }
        }
        .alert(L10n.tr("alert.no_lives.title"), isPresented: $showNoLivesAlert) {
            Button("OK", role: .cancel) {}
        } message: {
            if let countdown = progress.nextLifeCountdownText {
                Text(L10n.trf("alert.no_lives.body_countdown", countdown))
            } else {
                Text(L10n.tr("alert.no_lives.body"))
            }
        }
        .alert(L10n.tr("alert.abandoned_life.title"), isPresented: $showAbandonedLifeAlert) {
            Button("OK", role: .cancel) {}
        } message: {
            Text(L10n.trf("alert.abandoned_life.message", progress.lives, LevelProgressStore.maxLives))
        }
    }

    private var duoColumnStyle: DuoColumn.Style {
        switch screen {
        case .playing:
            return .passthrough
        case .chapters, .levels:
            return .dodgeFold
        default:
            return .hub
        }
    }

    private var selectedAdventure: AdventureDefinition? {
        AdventureCatalog.adventure(id: selectedAdventureID) ?? AdventureCatalog.defaultPlayable
    }

    private func openContinue() {
        progress.refreshLives()
        guard progress.canPlay else {
            showNoLivesAlert = true
            return
        }
        let adventureID = progress.resolveContinueAdventureID()
        progress.selectAdventure(adventureID)
        selectedAdventureID = adventureID
        let level = progress.continueLevel
        let chapter = progress.continueChapter
        activeChapterID = chapter.id
        if !progress.hasSeenIntro(for: chapter.id) {
            withAnimation(.easeInOut(duration: 0.25)) {
                screen = .story(chapterID: chapter.id, mode: .intro)
            }
        } else {
            start(level: level, returningTo: .levels(chapterID: chapter.id))
        }
    }

    private func openChapter(_ chapter: ChapterDefinition) {
        guard progress.isChapterUnlocked(chapter.id, adventureID: selectedAdventureID) else { return }
        activeChapterID = chapter.id
        if !progress.hasSeenIntro(for: chapter.id) {
            withAnimation(.easeInOut(duration: 0.25)) {
                screen = .story(chapterID: chapter.id, mode: .intro)
            }
        } else {
            withAnimation(.easeInOut(duration: 0.25)) {
                screen = .levels(chapterID: chapter.id)
            }
        }
    }

    private func start(level: LevelDefinition, returningTo: AppScreen) {
        progress.refreshLives()
        guard progress.canPlay else {
            showNoLivesAlert = true
            return
        }
        // Daily is not a campaign adventure — keep active campaign progress intact.
        if level.adventureId != AdventureID.daily {
            guard progress.isUnlocked(level.id, adventureID: level.adventureId) else { return }
            progress.selectAdventure(level.adventureId)
            selectedAdventureID = level.adventureId
            activeChapterID = level.chapterId
        }
        BoardThemeContext.current = BoardTheme.forAdventure(level.adventureId)
        playReturnScreen = returningTo
        activeGame = Match3Game(level: level)
        withAnimation(.easeInOut(duration: 0.25)) {
            screen = .playing
        }
    }

    private func openTutorial(returningTo: AppScreen) {
        returnScreenAfterTutorial = returningTo
        withAnimation(.easeInOut(duration: 0.25)) {
            screen = .tutorial
        }
    }

    private var background: some View {
        Group {
            if usesWorldScene {
                HubWorldBackground(
                    dim: screen == .menu ? 0.18 : 0.26,
                    adventureID: hubBackgroundAdventureID
                )
            } else {
                LinearGradient(
                    colors: [
                        Color(red: 0.12, green: 0.10, blue: 0.22),
                        Color(red: 0.22, green: 0.12, blue: 0.28),
                        Color(red: 0.10, green: 0.16, blue: 0.30)
                    ],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                )
                .ignoresSafeArea()
                .overlay {
                    RadialGradient(
                        colors: [Color.pink.opacity(0.18), .clear],
                        center: .topTrailing,
                        startRadius: 20,
                        endRadius: 420
                    )
                    .ignoresSafeArea()
                }
            }
        }
    }

    private var usesWorldScene: Bool {
        if case .playing = screen { return false }
        return true
    }

    /// Chapter/level maps inherit the active adventure scene; hub home stays Primordial.
    private var hubBackgroundAdventureID: String {
        switch screen {
        case .chapters, .levels:
            return selectedAdventureID
        default:
            return AdventureID.primordial
        }
    }

    private func syncMusicForCurrentScreen() {
        // menu_sound loops across hub and all gameplay (settings toggle still applies).
        HubMusicPlayer.shared.setHubActive(true)
    }

    /// Local simulator capture only. Not used in Release.
    private static var launchScreen: AppScreen {
        #if DEBUG
        let args = ProcessInfo.processInfo.arguments
        if args.contains("-gmDaily") { return .daily }
        if args.contains("-gmStory") { return .story(chapterID: 1, mode: .intro) }
        if args.contains("-gmAdventures") { return .adventures }
        if args.contains("-gmChapters") { return .chapters }
        if args.contains("-gmLevels") { return .levels(chapterID: 1) }
        if args.contains("-gmShop") { return .shop }
        if args.contains("-gmSettings") { return .settings }
        if args.contains("-gmLibrary") { return .library }
        if args.contains("-gmBook") { return .libraryBook(adventureID: AdventureID.primordial) }
        if args.contains("-gmBookShadow") { return .libraryBook(adventureID: AdventureID.shadowSea) }
        if args.contains("-gmStamps") { return .dailyStamps(celebration: nil) }
        if args.contains("-gmTutorial") { return .tutorial }
        #endif
        return .menu
    }
}

#Preview {
    ContentView()
        .environment(AppLanguageStore.shared)
        .environment(GameCenterService.shared)
        .environment(StoreKitService.shared)
}
