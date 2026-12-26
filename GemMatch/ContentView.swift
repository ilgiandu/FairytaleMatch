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
    @State private var navigationDirection: ScreenNavigationDirection = .forward
    @State private var outgoingScreen: AppScreen?
    @State private var screenTransitionProgress: CGFloat = 1
    @State private var isScreenTransitioning = false
    @State private var screenTransitionGeneration = 0
    @Environment(\.scenePhase) private var scenePhase
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(AppLanguageStore.self) private var language
    @Environment(GameCenterService.self) private var gameCenter

    var body: some View {
        ZStack {
            Color(red: 0.12, green: 0.10, blue: 0.22)
                .ignoresSafeArea()

            background

            GeometryReader { geo in
                ZStack {
                    if let outgoingScreen {
                        screenLayer(
                            outgoingScreen,
                            role: .outgoing,
                            containerWidth: geo.size.width
                        )
                    }
                    screenLayer(
                        screen,
                        role: isScreenTransitioning ? .incoming : nil,
                        containerWidth: geo.size.width
                    )
                }
                .frame(width: geo.size.width, height: geo.size.height)
                .clipped()
            }
            .id("\(language.preference.rawValue)-\(language.languageCode)")
            .environment(\.locale, language.locale)

            if MotionPolicy.screenTransitionBlocksInput(isTransitioning: isScreenTransitioning) {
                Color.clear
                    .contentShape(Rectangle())
                    .ignoresSafeArea()
                    .accessibilityHidden(true)
            }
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

    @ViewBuilder
    private func screenLayer(
        _ layerScreen: AppScreen,
        role: ScreenTransitionRole?,
        containerWidth: CGFloat
    ) -> some View {
        screenContent(for: layerScreen)
            .duoColumn(duoColumnStyle(for: layerScreen))
            .background {
                if role != nil {
                    screenTransitionBackdrop(for: layerScreen)
                }
            }
            .offset(x: layerOffset(role: role, containerWidth: containerWidth))
            .opacity(layerOpacity(role: role))
            .shadow(
                color: .black.opacity(layerEdgeShadowOpacity(role: role)),
                radius: MotionPolicy.screenTransitionEdgeShadowRadius,
                x: MotionPolicy.screenTransitionEdgeShadowOffsetX,
                y: 0
            )
            .zIndex(layerZIndex(role: role))
            .allowsHitTesting(role != .outgoing)
            .id(screenKey(layerScreen))
    }

    private func screenKey(_ screen: AppScreen) -> String {
        switch screen {
        case .menu: return "menu"
        case .daily: return "daily"
        case .dailyStamps(let celebration):
            return "dailyStamps-\(celebration?.stampCount ?? -1)"
        case .adventures: return "adventures"
        case .library: return "library"
        case .libraryBook(let adventureID): return "libraryBook-\(adventureID)"
        case .chapters: return "chapters"
        case .story(let chapterID, let mode):
            return "story-\(chapterID)-\(mode == .intro ? "intro" : "outro")"
        case .levels(let chapterID): return "levels-\(chapterID)"
        case .shop: return "shop"
        case .settings: return "settings"
        case .playing: return "playing"
        case .tutorial: return "tutorial"
        }
    }

    private func layerOpacity(role: ScreenTransitionRole?) -> Double {
        guard let role else { return 1 }
        return MotionPolicy.screenTransitionOpacity(
            role: role,
            progress: Double(screenTransitionProgress),
            reduceMotion: reduceMotion
        )
    }

    private func layerOffset(role: ScreenTransitionRole?, containerWidth: CGFloat) -> CGFloat {
        guard let role else { return 0 }
        return MotionPolicy.screenTransitionOffsetX(
            role: role,
            direction: navigationDirection,
            progress: Double(screenTransitionProgress),
            width: containerWidth,
            reduceMotion: reduceMotion
        )
    }

    private func layerZIndex(role: ScreenTransitionRole?) -> Double {
        guard let role else { return 1 }
        return MotionPolicy.screenTransitionZIndex(role: role, direction: navigationDirection)
    }

    private func layerEdgeShadowOpacity(role: ScreenTransitionRole?) -> Double {
        guard let role else { return 0 }
        guard MotionPolicy.showsScreenTransitionEdgeShadow(
            role: role,
            direction: navigationDirection,
            reduceMotion: reduceMotion
        ) else { return 0 }
        return MotionPolicy.screenTransitionEdgeShadowOpacity
    }

    /// Hub pages are transparent over the shared scene, so each sliding page carries its own opaque fill.
    @ViewBuilder
    private func screenTransitionBackdrop(for layerScreen: AppScreen) -> some View {
        if case .playing = layerScreen {
            playScreenFallbackBackground
        } else {
            HubWorldBackground(
                dim: layerScreen == .menu ? 0.18 : 0.26,
                adventureID: hubBackgroundAdventureID(for: layerScreen)
            )
        }
    }

    private var playScreenFallbackBackground: some View {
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

    @ViewBuilder
    private func screenContent(for screen: AppScreen) -> some View {
        switch screen {
        case .menu:
            HomeMenuView(
                progress: progress,
                onContinue: {
                    openContinue()
                },
                onLevels: {
                    navigate(to: .adventures, direction: .forward)
                },
                onDaily: {
                    navigate(to: .daily, direction: .forward)
                },
                onShop: {
                    navigate(to: .shop, direction: .forward)
                },
                onTutorial: {
                    openTutorial(returningTo: .menu)
                },
                onSettings: {
                    navigate(to: .settings, direction: .forward)
                },
                onGameCenter: {
                    gameCenter.presentDashboard()
                },
                onNoLives: {
                    showNoLivesAlert = true
                }
            )

        case .daily:
            DailyChallengeView(
                progress: progress,
                onBack: {
                    navigate(to: .menu, direction: .back)
                },
                onPlay: { level in
                    start(level: level, returningTo: .daily)
                },
                onOpenStamps: {
                    progress.refreshDailyStampStreak()
                    navigate(to: .dailyStamps(celebration: nil), direction: .forward)
                },
                onNoLives: {
                    showNoLivesAlert = true
                }
            )

        case .dailyStamps(let celebration):
            DailyStampCardView(
                progress: progress,
                celebration: celebration,
                onDone: {
                    navigate(to: .daily, direction: .back)
                }
            )

        case .adventures:
            AdventureMapView(
                progress: progress,
                onBack: {
                    navigate(to: .menu, direction: .back)
                },
                onOpenAdventure: { adventure in
                    progress.selectAdventure(adventure.id)
                    selectedAdventureID = adventure.id
                    navigate(to: .chapters, direction: .forward)
                },
                onOpenLibrary: {
                    navigate(to: .library, direction: .forward)
                }
            )

        case .library:
            StoryLibraryView(
                progress: progress,
                onBack: {
                    navigate(to: .adventures, direction: .back)
                },
                onOpenBook: { adventureID in
                    navigate(to: .libraryBook(adventureID: adventureID), direction: .forward)
                }
            )

        case .libraryBook(let adventureID):
            StoryBookReaderView(
                progress: progress,
                adventureID: adventureID,
                onBack: {
                    navigate(to: .library, direction: .back)
                }
            )

        case .chapters:
            ChapterMapView(
                progress: progress,
                adventureTitle: selectedAdventure?.displayTitle ?? L10n.tr("adventure.primordial.title"),
                adventureID: selectedAdventureID,
                isAdventureAvailable: progress.isAdventurePlayable(id: selectedAdventureID),
                onBack: {
                    navigate(to: .adventures, direction: .back)
                },
                onOpenChapter: { chapter in
                    openChapter(chapter)
                }
            )

        case .story(let chapterID, let mode):
            if let chapter = LevelCatalog.chapter(id: chapterID, adventureID: selectedAdventureID) {
                ChapterStoryView(
                    chapter: chapter,
                    mode: mode == .intro ? .intro : .outro,
                    onContinue: {
                        finishStory(chapterID: chapterID, mode: mode)
                    },
                    onSkipToMap: {
                        finishStory(chapterID: chapterID, mode: mode)
                    }
                )
            }

        case .levels(let chapterID):
            if let chapter = LevelCatalog.chapter(id: chapterID, adventureID: selectedAdventureID) {
                LevelMapView(
                    progress: progress,
                    chapter: chapter,
                    onBack: {
                        navigate(to: .chapters, direction: .back)
                    },
                    onShowStory: {
                        navigate(to: .story(chapterID: chapterID, mode: .intro), direction: .forward)
                    },
                    onNoLives: {
                        showNoLivesAlert = true
                    },
                    onPlay: { level in
                        start(level: level, returningTo: .levels(chapterID: chapterID))
                    }
                )
            }

        case .shop:
            ShopView(progress: progress, store: StoreKitService.shared) {
                navigate(to: .menu, direction: .back)
            }

        case .settings:
            SettingsView(language: language, gameCenter: gameCenter, progress: progress) {
                navigate(to: .menu, direction: .back)
            }

        case .playing:
            if let activeGame {
                GamePlayView(
                    game: activeGame,
                    progress: progress,
                    onBack: {
                        if playReturnScreen == .daily, let celebration = pendingDailyStampCelebration {
                            pendingDailyStampCelebration = nil
                            navigate(to: .dailyStamps(celebration: celebration), direction: .forward)
                        } else {
                            navigate(to: playReturnScreen, direction: .back)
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
                                navigate(to: .story(chapterID: chapter.id, mode: .outro), direction: .forward)
                            }
                        }
                    },
                    onNoLives: {
                        showNoLivesAlert = true
                    }
                )
                .environment(\.boardTheme, BoardTheme.forAdventure(activeGame.level.adventureId))
            }

        case .tutorial:
            TutorialView {
                progress.completeTutorial()
                navigate(to: returnScreenAfterTutorial, direction: .back)
            }
        }
    }

    private func duoColumnStyle(for screen: AppScreen) -> DuoColumn.Style {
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

    private func navigate(to newScreen: AppScreen, direction: ScreenNavigationDirection) {
        guard newScreen != screen else { return }
        navigationDirection = direction
        beginScreenTransition(from: screen, to: newScreen)
        screen = newScreen
    }

    private func beginScreenTransition(from oldScreen: AppScreen, to newScreen: AppScreen) {
        guard oldScreen != newScreen else { return }
        screenTransitionGeneration += 1
        let generation = screenTransitionGeneration
        var reset = Transaction()
        reset.disablesAnimations = true
        withTransaction(reset) {
            outgoingScreen = oldScreen
            screenTransitionProgress = 0
            isScreenTransitioning = true
        }
        withAnimation(MotionPolicy.screenTransitionAnimation(reduceMotion: reduceMotion)) {
            screenTransitionProgress = 1
        } completion: {
            guard generation == screenTransitionGeneration else { return }
            var settle = Transaction()
            settle.disablesAnimations = true
            withTransaction(settle) {
                outgoingScreen = nil
                isScreenTransitioning = false
                screenTransitionProgress = 1
            }
        }
    }

    private func finishStory(chapterID: Int, mode: AppScreen.StoryMode) {
        if mode == .intro {
            progress.markIntroSeen(chapterID)
            navigate(to: .levels(chapterID: chapterID), direction: .forward)
        } else {
            progress.markOutroSeen(chapterID)
            navigate(to: .chapters, direction: .back)
        }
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
            navigate(to: .story(chapterID: chapter.id, mode: .intro), direction: .forward)
        } else {
            start(level: level, returningTo: .levels(chapterID: chapter.id))
        }
    }

    private func openChapter(_ chapter: ChapterDefinition) {
        guard progress.isChapterUnlocked(chapter.id, adventureID: selectedAdventureID) else { return }
        activeChapterID = chapter.id
        if !progress.hasSeenIntro(for: chapter.id) {
            navigate(to: .story(chapterID: chapter.id, mode: .intro), direction: .forward)
        } else {
            navigate(to: .levels(chapterID: chapter.id), direction: .forward)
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
        navigate(to: .playing, direction: .forward)
    }

    private func openTutorial(returningTo: AppScreen) {
        returnScreenAfterTutorial = returningTo
        navigate(to: .tutorial, direction: .forward)
    }

    private var background: some View {
        Group {
            if usesWorldScene {
                HubWorldBackground(
                    dim: backgroundDimScreen == .menu ? 0.18 : 0.26,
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

    /// During a forward page turn the outgoing screen stays underneath, so the backdrop follows it.
    /// During a back page turn the destination is already underneath, so the backdrop follows the arrival.
    private var backgroundScreen: AppScreen {
        if isScreenTransitioning, navigationDirection == .forward, let outgoingScreen {
            return outgoingScreen
        }
        return screen
    }

    /// Dim follows the destination on hub pages so the scene does not snap when the outgoing page is removed.
    private var backgroundDimScreen: AppScreen {
        if case .playing = screen { return backgroundScreen }
        return screen
    }

    private var usesWorldScene: Bool {
        if case .playing = backgroundScreen { return false }
        return true
    }

    /// Chapter/level maps inherit the active adventure scene; hub home stays Primordial.
    private var hubBackgroundAdventureID: String {
        hubBackgroundAdventureID(for: backgroundScreen)
    }

    private func hubBackgroundAdventureID(for screen: AppScreen) -> String {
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
