import Foundation
import Observation

@Observable
@MainActor
final class LevelProgressStore {
    private let tutorialKey = "gemmatch.tutorialSeen"
    private let soundKey = "gemmatch.soundEnabled" // legacy (pre music/sfx split)
    private let musicKey = "gemmatch.musicEnabled"
    private let sfxKey = "gemmatch.sfxEnabled"
    private let boostersKey = "gemmatch.boosters"
    private let starterGiftKey = "gemmatch.starterBoostersGranted"
    private let seenObstacleTipsKey = "gemmatch.seenObstacleTips"
    private let livesKey = "gemmatch.lives"
    private let lifeTimerKey = "gemmatch.lifeTimerStart"
    private let dailyClearedDayKey = "gemmatch.daily.clearedDay"
    private let dailyStarsKey = "gemmatch.daily.stars"
    private let activeAttemptKey = "gemmatch.activeAttemptPending"
    private let dailyStampCountKey = "gemmatch.daily.stampCount"
    private let dailyStampDayKey = "gemmatch.daily.stampDay"
    private let infiniteLivesUntilKey = "gemmatch.infiniteLivesUntil"

    static let maxLives = 5
    /// Soft ceiling for IAP overflow (regen still fills only up to `maxLives`).
    static let absoluteMaxLives = 99
    static let lifeRegenSeconds: TimeInterval = 30 * 60
    static let dailyStampSlots = 10
    static let dailyStampMilestones: [Int: DailyStampReward] = [
        3: .bomb,
        5: .colorBlast,
        7: .extraMoves,
        10: .crystalWeek
    ]

    /// Adventure whose level progress APIs currently read/write.
    var activeAdventureID: String = AdventureID.primordial

    #if DEBUG
    private static let debugUnlockKey = "gemmatch.debug.unlockAllContent"
    /// Dev-only: unlocks content + infinite lives/boosters (no consume). Stripped from Release.
    var debugUnlockAllContent: Bool = false {
        didSet {
            UserDefaults.standard.set(debugUnlockAllContent, forKey: Self.debugUnlockKey)
        }
    }

    private var isDebugGodMode: Bool { debugUnlockAllContent }
    #else
    private var isDebugGodMode: Bool { false }
    #endif

    private var highestUnlockedByAdventure: [String: Int] = [:]
    private var clearedByAdventure: [String: Set<Int>] = [:]
    private var starsByAdventure: [String: [Int: Int]] = [:]
    private var seenIntrosByAdventure: [String: Set<Int>] = [:]
    private var seenOutrosByAdventure: [String: Set<Int>] = [:]

    private(set) var hasSeenTutorial: Bool
    private(set) var boosterCounts: [BoosterKind: Int]
    private(set) var seenObstacleTips: Set<String>
    private(set) var lives: Int
    /// When set and in the future, life loss is disabled (“vite piene”).
    private(set) var infiniteLivesUntil: Date?
    /// Anchor for the next life; nil when lives are at or above the regen cap.
    private(set) var lifeTimerStart: Date?
    private(set) var dailyClearedDayKeyValue: String?
    private(set) var dailyStarsToday: Int = 0
    /// Consecutive daily clears (gems), 0...dailyStampSlots.
    private(set) var dailyStampCount: Int = 0
    private(set) var dailyStampDayKeyValue: String?
    /// UI-facing streak progress (full collection while Debug unlock-all is on).
    var displayedDailyStampCount: Int {
        #if DEBUG
        if debugUnlockAllContent { return Self.dailyStampSlots }
        #endif
        return dailyStampCount
    }
    /// Persisted: an in-progress attempt that must cost a life if the app is killed.
    private(set) var hasActiveAttemptPending: Bool = false
    var isMusicEnabled: Bool {
        didSet {
            UserDefaults.standard.set(isMusicEnabled, forKey: musicKey)
            GameFeedback.isMusicEnabled = isMusicEnabled
            HubMusicPlayer.shared.syncPlayback()
        }
    }

    var isSFXEnabled: Bool {
        didSet {
            UserDefaults.standard.set(isSFXEnabled, forKey: sfxKey)
            GameFeedback.isSFXEnabled = isSFXEnabled
        }
    }

    init() {
        hasSeenTutorial = UserDefaults.standard.bool(forKey: tutorialKey)
        // Legacy soft currency removed; drop leftover key if present.
        UserDefaults.standard.removeObject(forKey: "gemmatch.coins")

        var counts: [BoosterKind: Int] = [:]
        if let stored = UserDefaults.standard.dictionary(forKey: boostersKey) as? [String: Int] {
            for kind in BoosterKind.allCases {
                counts[kind] = max(0, stored[kind.rawValue] ?? 0)
            }
        } else {
            for kind in BoosterKind.allCases {
                counts[kind] = BoosterKind.startingCount
            }
        }
        boosterCounts = counts

        if let tips = UserDefaults.standard.array(forKey: seenObstacleTipsKey) as? [String] {
            seenObstacleTips = Set(tips)
        } else {
            seenObstacleTips = []
        }

        let loadedLives: Int
        if UserDefaults.standard.object(forKey: livesKey) == nil {
            loadedLives = Self.maxLives
        } else {
            loadedLives = min(Self.absoluteMaxLives, max(0, UserDefaults.standard.integer(forKey: livesKey)))
        }
        lives = loadedLives
        if let interval = UserDefaults.standard.object(forKey: lifeTimerKey) as? Double {
            lifeTimerStart = Date(timeIntervalSince1970: interval)
        } else {
            lifeTimerStart = loadedLives < Self.maxLives ? Date() : nil
        }

        if let infiniteInterval = UserDefaults.standard.object(forKey: infiniteLivesUntilKey) as? Double {
            let until = Date(timeIntervalSince1970: infiniteInterval)
            if until > Date() {
                infiniteLivesUntil = until
            } else {
                infiniteLivesUntil = nil
                UserDefaults.standard.removeObject(forKey: infiniteLivesUntilKey)
            }
        } else {
            infiniteLivesUntil = nil
        }

        let todayKey = DailyChallenge.dayKey()
        let storedDay = UserDefaults.standard.string(forKey: dailyClearedDayKey)
        dailyClearedDayKeyValue = storedDay
        if storedDay == todayKey {
            dailyStarsToday = max(0, UserDefaults.standard.integer(forKey: dailyStarsKey))
        } else {
            dailyStarsToday = 0
        }

        hasActiveAttemptPending = UserDefaults.standard.bool(forKey: activeAttemptKey)

        dailyStampCount = min(
            Self.dailyStampSlots,
            max(0, UserDefaults.standard.integer(forKey: dailyStampCountKey))
        )
        dailyStampDayKeyValue = UserDefaults.standard.string(forKey: dailyStampDayKey)

        if UserDefaults.standard.object(forKey: musicKey) == nil,
           UserDefaults.standard.object(forKey: sfxKey) == nil {
            let legacy = UserDefaults.standard.object(forKey: soundKey) == nil
                ? true
                : UserDefaults.standard.bool(forKey: soundKey)
            isMusicEnabled = legacy
            isSFXEnabled = legacy
        } else {
            isMusicEnabled = UserDefaults.standard.object(forKey: musicKey) == nil
                ? true
                : UserDefaults.standard.bool(forKey: musicKey)
            isSFXEnabled = UserDefaults.standard.object(forKey: sfxKey) == nil
                ? true
                : UserDefaults.standard.bool(forKey: sfxKey)
        }
        GameFeedback.isMusicEnabled = isMusicEnabled
        GameFeedback.isSFXEnabled = isSFXEnabled
        HubMusicPlayer.shared.syncPlayback()

        #if DEBUG
        debugUnlockAllContent = UserDefaults.standard.bool(forKey: Self.debugUnlockKey)
        #endif

        for adventure in [AdventureID.primordial, AdventureID.shadowSea] {
            loadAdventureProgress(adventure)
        }

        if !UserDefaults.standard.bool(forKey: starterGiftKey) {
            for kind in BoosterKind.allCases {
                boosterCounts[kind] = max(boosterCounts[kind] ?? 0, BoosterKind.startingCount)
            }
            UserDefaults.standard.set(true, forKey: starterGiftKey)
            persistBoosters()
        }

        for adventure in [AdventureID.primordial, AdventureID.shadowSea] {
            var stars = starsByAdventure[adventure] ?? [:]
            for id in clearedByAdventure[adventure] ?? [] where stars[id] == nil {
                stars[id] = 1
            }
            starsByAdventure[adventure] = stars
            persistStars(for: adventure)
        }
        refreshLives()
        refreshDailyStampStreak()
    }

    // MARK: - Active adventure accessors

    private(set) var highestUnlocked: Int {
        get { highestUnlockedByAdventure[activeAdventureID] ?? 1 }
        set { highestUnlockedByAdventure[activeAdventureID] = newValue }
    }

    private(set) var clearedLevels: Set<Int> {
        get { clearedByAdventure[activeAdventureID] ?? [] }
        set { clearedByAdventure[activeAdventureID] = newValue }
    }

    private(set) var starsByLevel: [Int: Int] {
        get { starsByAdventure[activeAdventureID] ?? [:] }
        set { starsByAdventure[activeAdventureID] = newValue }
    }

    private var seenIntroChapterIds: Set<Int> {
        get { seenIntrosByAdventure[activeAdventureID] ?? [] }
        set { seenIntrosByAdventure[activeAdventureID] = newValue }
    }

    private var seenOutroChapterIds: Set<Int> {
        get { seenOutrosByAdventure[activeAdventureID] ?? [] }
        set { seenOutrosByAdventure[activeAdventureID] = newValue }
    }

    var continueLevel: LevelDefinition {
        continueLevel(for: activeAdventureID)
    }

    var continueChapter: ChapterDefinition {
        continueChapter(for: activeAdventureID)
    }

    func continueLevel(for adventureID: String) -> LevelDefinition {
        let catalog = LevelCatalog.all(for: adventureID)
        let cleared = clearedByAdventure[adventureID] ?? []
        if let next = catalog.first(where: { isUnlocked($0.id, adventureID: adventureID) && !cleared.contains($0.id) }) {
            return next
        }
        // All cleared (or edge case): stay on last unlocked / last catalog level.
        if let lastUnlocked = catalog.last(where: { isUnlocked($0.id, adventureID: adventureID) }) {
            return lastUnlocked
        }
        return catalog[0]
    }

    func continueChapter(for adventureID: String) -> ChapterDefinition {
        let level = continueLevel(for: adventureID)
        return LevelCatalog.chapter(containingLevelID: level.id, adventureID: adventureID)
            ?? LevelCatalog.chapters(for: adventureID)[0]
    }

    func hasStartedAdventure(_ adventureID: String) -> Bool {
        !(clearedByAdventure[adventureID] ?? []).isEmpty
    }

    var totalStars: Int {
        starsByLevel.values.reduce(0, +)
    }

    var maxStars: Int {
        LevelCatalog.all(for: activeAdventureID).count * 3
    }

    /// Total stars across all playable adventures (Game Center).
    var totalStarsAllAdventures: Int {
        [AdventureID.primordial, AdventureID.shadowSea].reduce(0) { partial, adventure in
            partial + (starsByAdventure[adventure] ?? [:]).values.reduce(0, +)
        }
    }

    /// Cleared level count for Game Center (primordial campaign only).
    var primordialClearedCount: Int {
        (clearedByAdventure[AdventureID.primordial] ?? []).count
    }

    var primordialTotalStars: Int {
        (starsByAdventure[AdventureID.primordial] ?? [:]).values.reduce(0, +)
    }

    func selectAdventure(_ adventureID: String) {
        activeAdventureID = adventureID
        BoardThemeContext.current = BoardTheme.forAdventure(adventureID)
    }

    func isAdventurePlayable(_ adventure: AdventureDefinition) -> Bool {
        #if DEBUG
        // God mode: unlock Primordial + Shadow Sea (even while store-gated as coming soon).
        if debugUnlockAllContent,
           adventure.id == AdventureID.primordial || adventure.id == AdventureID.shadowSea {
            return true
        }
        #endif
        guard let required = adventure.unlockAfterPrimordialLevel else { return false }
        if required == 0 { return true }
        return isCleared(required, adventureID: AdventureID.primordial)
    }

    func isAdventurePlayable(id adventureID: String) -> Bool {
        guard let adventure = AdventureCatalog.adventure(id: adventureID) else { return false }
        return isAdventurePlayable(adventure)
    }

    func totalStars(for adventureID: String) -> Int {
        (starsByAdventure[adventureID] ?? [:]).values.reduce(0, +)
    }

    func maxStars(for adventureID: String) -> Int {
        LevelCatalog.all(for: adventureID).count * 3
    }

    func isUnlocked(_ levelID: Int) -> Bool {
        isUnlocked(levelID, adventureID: activeAdventureID)
    }

    /// Within a chapter: level 1 opens with the chapter; each next level only after the previous is cleared.
    func isUnlocked(_ levelID: Int, adventureID: String) -> Bool {
        #if DEBUG
        if debugUnlockAllContent { return true }
        #endif
        // Daily challenge is always playable when offered.
        if adventureID == AdventureID.daily { return true }

        guard let level = LevelCatalog.level(id: levelID, adventureID: adventureID),
              let chapter = LevelCatalog.chapter(id: level.chapterId, adventureID: adventureID),
              isChapterUnlocked(chapter.id, adventureID: adventureID),
              let index = chapter.levels.firstIndex(where: { $0.id == levelID })
        else { return false }

        if index == 0 { return true }
        return isCleared(chapter.levels[index - 1].id, adventureID: adventureID)
    }

    func isCleared(_ levelID: Int) -> Bool {
        clearedLevels.contains(levelID)
    }

    func isCleared(_ levelID: Int, adventureID: String) -> Bool {
        (clearedByAdventure[adventureID] ?? []).contains(levelID)
    }

    func stars(for levelID: Int) -> Int {
        starsByLevel[levelID] ?? 0
    }

    func isChapterUnlocked(_ chapterID: Int) -> Bool {
        isChapterUnlocked(chapterID, adventureID: activeAdventureID)
    }

    /// Chapter N unlocks only after every level in chapter N-1 is cleared. Chapter 1 is always open.
    func isChapterUnlocked(_ chapterID: Int, adventureID: String) -> Bool {
        #if DEBUG
        if debugUnlockAllContent {
            return LevelCatalog.chapter(id: chapterID, adventureID: adventureID) != nil
        }
        #endif
        guard LevelCatalog.chapter(id: chapterID, adventureID: adventureID) != nil else { return false }
        if chapterID <= 1 { return true }
        return isChapterCleared(chapterID - 1, adventureID: adventureID)
    }

    func isChapterCleared(_ chapterID: Int) -> Bool {
        isChapterCleared(chapterID, adventureID: activeAdventureID)
    }

    func isChapterCleared(_ chapterID: Int, adventureID: String) -> Bool {
        guard let chapter = LevelCatalog.chapter(id: chapterID, adventureID: adventureID) else { return false }
        #if DEBUG
        if debugUnlockAllContent { return true }
        #endif
        return chapter.levels.allSatisfy { isCleared($0.id, adventureID: adventureID) }
    }

    func clearedChapterCount(for adventureID: String) -> Int {
        LevelCatalog.chapters(for: adventureID).filter {
            isChapterCleared($0.id, adventureID: adventureID)
        }.count
    }

    func stars(forChapter chapterID: Int) -> Int {
        guard let chapter = LevelCatalog.chapter(id: chapterID, adventureID: activeAdventureID) else { return 0 }
        return chapter.levels.reduce(0) { $0 + stars(for: $1.id) }
    }

    func maxStars(forChapter chapterID: Int) -> Int {
        guard let chapter = LevelCatalog.chapter(id: chapterID, adventureID: activeAdventureID) else { return 0 }
        return chapter.levels.count * 3
    }

    func hasSeenIntro(for chapterID: Int) -> Bool {
        seenIntroChapterIds.contains(chapterID)
    }

    func markIntroSeen(_ chapterID: Int) {
        var seen = seenIntroChapterIds
        seen.insert(chapterID)
        seenIntroChapterIds = seen
        persistIntros(for: activeAdventureID)
    }

    func hasSeenOutro(for chapterID: Int) -> Bool {
        seenOutroChapterIds.contains(chapterID)
    }

    func markOutroSeen(_ chapterID: Int) {
        var seen = seenOutroChapterIds
        seen.insert(chapterID)
        seenOutroChapterIds = seen
        persistOutros(for: activeAdventureID)
    }

    func isDailyCleared(for date: Date = Date()) -> Bool {
        dailyClearedDayKeyValue == DailyChallenge.dayKey(for: date)
    }

    func dailyStars(for date: Date = Date()) -> Int {
        DailyChallenge.dayKey(for: date) == dailyClearedDayKeyValue ? dailyStarsToday : 0
    }

    /// Marks today's daily challenge cleared (first clear of the day).
    func markDailyCleared(stars: Int, date: Date = Date()) {
        let key = DailyChallenge.dayKey(for: date)
        let earned = min(3, max(1, stars))

        dailyClearedDayKeyValue = key
        dailyStarsToday = max(dailyStarsToday, earned)
        UserDefaults.standard.set(key, forKey: dailyClearedDayKey)
        UserDefaults.standard.set(dailyStarsToday, forKey: dailyStarsKey)
    }

    /// Adds today's stamp if the daily was newly cleared and the streak is intact.
    @discardableResult
    func registerDailyStampIfNeeded(date: Date = Date(), calendar: Calendar = .current) -> DailyStampEvent? {
        refreshDailyStampStreak(date: date, calendar: calendar)

        let today = DailyChallenge.dayKey(for: date, calendar: calendar)
        guard isDailyCleared(for: date) else { return nil }
        guard dailyStampDayKeyValue != today else { return nil }

        let newCount = min(Self.dailyStampSlots, dailyStampCount + 1)
        dailyStampCount = newCount
        dailyStampDayKeyValue = today
        persistDailyStamps()

        let reward = Self.dailyStampMilestones[newCount]
        if let reward {
            grantStampReward(reward)
        }

        return DailyStampEvent(stampCount: newCount, reward: reward)
    }

    /// Resets the stamp streak if a calendar day was skipped.
    func refreshDailyStampStreak(date: Date = Date(), calendar: Calendar = .current) {
        guard let last = dailyStampDayKeyValue else {
            if dailyStampCount != 0 {
                dailyStampCount = 0
                persistDailyStamps()
            }
            return
        }

        let today = DailyChallenge.dayKey(for: date, calendar: calendar)
        if last == today { return }

        if let yesterday = calendar.date(byAdding: .day, value: -1, to: date) {
            let yesterdayKey = DailyChallenge.dayKey(for: yesterday, calendar: calendar)
            if last == yesterdayKey { return }
        }

        dailyStampCount = 0
        dailyStampDayKeyValue = nil
        persistDailyStamps()
    }

    var hasCollectedDailyStampToday: Bool {
        dailyStampDayKeyValue == DailyChallenge.dayKey()
    }

    private func grantStampReward(_ reward: DailyStampReward) {
        switch reward {
        case .bomb:
            grantBooster(.bombPack, count: 1)
        case .colorBlast:
            grantBooster(.colorBlast, count: 1)
        case .extraMoves:
            grantBooster(.extraMoves, count: 1)
        case .crystalWeek:
            grantBooster(.bombPack, count: 1)
            grantBooster(.colorBlast, count: 1)
            grantBooster(.extraMoves, count: 1)
        }
    }

    private func persistDailyStamps() {
        UserDefaults.standard.set(dailyStampCount, forKey: dailyStampCountKey)
        if let dailyStampDayKeyValue {
            UserDefaults.standard.set(dailyStampDayKeyValue, forKey: dailyStampDayKey)
        } else {
            UserDefaults.standard.removeObject(forKey: dailyStampDayKey)
        }
    }

    func nextUnseenObstacleTip(for level: LevelDefinition) -> ObstacleTipKind? {
        let theme = BoardTheme.forAdventure(level.adventureId)
        return ObstacleTipKind.tips(in: level.boardLayout).first {
            !seenObstacleTips.contains($0.storageKey(theme: theme))
        }
    }

    var canPlay: Bool {
        refreshInfiniteLives()
        if isDebugGodMode { return true }
        return hasInfiniteLives || lives > 0
    }

    var hasInfiniteLives: Bool {
        guard let until = infiniteLivesUntil else { return false }
        return until > Date()
    }

    var infiniteLivesCountdownText: String? {
        refreshInfiniteLives()
        guard let until = infiniteLivesUntil else { return nil }
        let remaining = max(0, until.timeIntervalSinceNow)
        guard remaining > 0 else { return nil }
        let total = Int(ceil(remaining))
        let minutes = total / 60
        let seconds = total % 60
        return String(format: "%d:%02d", minutes, seconds)
    }

    var timeUntilNextLife: TimeInterval? {
        refreshInfiniteLives()
        if hasInfiniteLives { return nil }
        guard lives < Self.maxLives, let start = lifeTimerStart else { return nil }
        let next = start.addingTimeInterval(Self.lifeRegenSeconds)
        return max(0, next.timeIntervalSinceNow)
    }

    var nextLifeCountdownText: String? {
        guard let remaining = timeUntilNextLife else { return nil }
        let total = Int(ceil(remaining))
        let minutes = total / 60
        let seconds = total % 60
        return String(format: "%d:%02d", minutes, seconds)
    }

    func refreshLives() {
        refreshInfiniteLives()
        guard lives < Self.maxLives else {
            if lifeTimerStart != nil {
                lifeTimerStart = nil
                persistLives()
            }
            return
        }

        let start = lifeTimerStart ?? Date()
        if lifeTimerStart == nil {
            lifeTimerStart = start
            persistLives()
        }

        let elapsed = Date().timeIntervalSince(start)
        let gained = Int(elapsed / Self.lifeRegenSeconds)
        guard gained > 0 else { return }

        lives = min(Self.maxLives, lives + gained)
        if lives >= Self.maxLives {
            lifeTimerStart = nil
        } else {
            lifeTimerStart = start.addingTimeInterval(Double(gained) * Self.lifeRegenSeconds)
        }
        persistLives()
    }

    @discardableResult
    func consumeLife() -> Bool {
        if isDebugGodMode { return true }
        refreshLives()
        if hasInfiniteLives {
            return true
        }
        guard lives > 0 else { return false }
        lives -= 1
        if lives < Self.maxLives, lifeTimerStart == nil {
            lifeTimerStart = Date()
        }
        persistLives()
        return true
    }

    /// Adds lives, allowing overflow above `maxLives` (IAP pack).
    func addLives(_ amount: Int) {
        guard amount > 0 else { return }
        refreshLives()
        lives = min(Self.absoluteMaxLives, lives + amount)
        if lives >= Self.maxLives {
            lifeTimerStart = nil
        }
        persistLives()
    }

    /// Starter IAP: at least full lives, no life loss for 30 minutes, +3 of each booster.
    func activateStarterPack() {
        refreshLives()
        lives = max(lives, Self.maxLives)
        lifeTimerStart = nil
        let duration = IAPProductID.starterInfiniteLivesSeconds
        let newUntil = Date().addingTimeInterval(duration)
        if let existing = infiniteLivesUntil, existing > newUntil {
            // Keep the longer window if somehow overlapping.
            infiniteLivesUntil = existing
        } else {
            infiniteLivesUntil = newUntil
        }
        persistInfiniteLives()
        persistLives()
        for kind in BoosterKind.allCases {
            grantBooster(kind, count: IAPProductID.starterBoosterCount)
        }
    }

    private func refreshInfiniteLives() {
        guard let until = infiniteLivesUntil, until <= Date() else { return }
        infiniteLivesUntil = nil
        UserDefaults.standard.removeObject(forKey: infiniteLivesUntilKey)
    }

    private func persistInfiniteLives() {
        if let infiniteLivesUntil {
            UserDefaults.standard.set(infiniteLivesUntil.timeIntervalSince1970, forKey: infiniteLivesUntilKey)
        } else {
            UserDefaults.standard.removeObject(forKey: infiniteLivesUntilKey)
        }
    }

    /// Call when the player has started an attempt (first move / board booster).
    func markActiveAttempt() {
        guard !hasActiveAttemptPending else { return }
        hasActiveAttemptPending = true
        UserDefaults.standard.set(true, forKey: activeAttemptKey)
    }

    /// Call when the attempt ends cleanly (win, loss life already taken, or quit with life).
    func clearActiveAttempt() {
        guard hasActiveAttemptPending else { return }
        hasActiveAttemptPending = false
        UserDefaults.standard.set(false, forKey: activeAttemptKey)
    }

    /// If the app was killed mid-attempt, charge a life once on next launch.
    @discardableResult
    func settleAbandonedAttemptIfNeeded() -> Bool {
        guard hasActiveAttemptPending else { return false }
        clearActiveAttempt()
        return consumeLife()
    }

    func markObstacleTipSeen(_ tip: ObstacleTipKind, adventureID: String) {
        let key = tip.storageKey(theme: BoardTheme.forAdventure(adventureID))
        seenObstacleTips.insert(key)
        UserDefaults.standard.set(Array(seenObstacleTips).sorted(), forKey: seenObstacleTipsKey)
    }

    #if DEBUG
    func clearSeenObstacleTips() {
        seenObstacleTips = []
        UserDefaults.standard.removeObject(forKey: seenObstacleTipsKey)
    }
    #endif

    /// Prefer unfinished primordial, else shadow if unlocked, else active.
    func resolveContinueAdventureID() -> String {
        let primordialLevels = LevelCatalog.all(for: AdventureID.primordial)
        let primordialCleared = clearedByAdventure[AdventureID.primordial] ?? []
        if primordialCleared.count < primordialLevels.count {
            return AdventureID.primordial
        }
        if isAdventurePlayable(id: AdventureID.shadowSea) {
            return AdventureID.shadowSea
        }
        return AdventureID.primordial
    }

    /// Returns true if this clear newly completed the chapter.
    @discardableResult
    func markCleared(_ levelID: Int, stars: Int) -> (bestStars: Int, chapterJustCompleted: ChapterDefinition?) {
        let adventureID = activeAdventureID
        let earned = min(3, max(1, stars))

        var cleared = clearedByAdventure[adventureID] ?? []
        cleared.insert(levelID)
        clearedByAdventure[adventureID] = cleared
        persistCleared(for: adventureID)

        var starsMap = starsByAdventure[adventureID] ?? [:]
        let previous = starsMap[levelID] ?? 0
        let best = max(previous, earned)
        starsMap[levelID] = best
        starsByAdventure[adventureID] = starsMap
        persistStars(for: adventureID)

        let next = levelID + 1
        let catalogCount = LevelCatalog.all(for: adventureID).count
        var unlocked = highestUnlockedByAdventure[adventureID] ?? 1
        if next <= catalogCount, next > unlocked {
            unlocked = next
            highestUnlockedByAdventure[adventureID] = unlocked
            persistUnlocked(for: adventureID)
        }

        var completed: ChapterDefinition?
        if let chapter = LevelCatalog.chapter(containingLevelID: levelID, adventureID: adventureID),
           chapter.levels.last?.id == levelID,
           !(seenOutrosByAdventure[adventureID] ?? []).contains(chapter.id) {
            completed = chapter
        }

        return (best, completed)
    }

    func boosterCount(_ kind: BoosterKind) -> Int {
        if isDebugGodMode {
            return max(boosterCounts[kind] ?? 0, 99)
        }
        return boosterCounts[kind] ?? 0
    }

    @discardableResult
    func consumeBooster(_ kind: BoosterKind) -> Bool {
        if isDebugGodMode { return true }
        let current = boosterCounts[kind] ?? 0
        guard current > 0 else { return false }
        boosterCounts[kind] = current - 1
        persistBoosters()
        return true
    }

    func grantBooster(_ kind: BoosterKind, count: Int = 1) {
        guard count > 0 else { return }
        boosterCounts[kind] = (boosterCounts[kind] ?? 0) + count
        persistBoosters()
    }

    func completeTutorial() {
        hasSeenTutorial = true
        UserDefaults.standard.set(true, forKey: tutorialKey)
    }

    // MARK: - Persistence keys

    private func unlockedKey(for adventureID: String) -> String {
        adventureID == AdventureID.primordial ? "gemmatch.unlockedLevel" : "gemmatch.\(adventureID).unlockedLevel"
    }

    private func clearedKey(for adventureID: String) -> String {
        adventureID == AdventureID.primordial ? "gemmatch.clearedLevels" : "gemmatch.\(adventureID).clearedLevels"
    }

    private func starsKey(for adventureID: String) -> String {
        adventureID == AdventureID.primordial ? "gemmatch.levelStars" : "gemmatch.\(adventureID).levelStars"
    }

    private func introsKey(for adventureID: String) -> String {
        adventureID == AdventureID.primordial ? "gemmatch.seenChapterIntros" : "gemmatch.\(adventureID).seenChapterIntros"
    }

    private func outrosKey(for adventureID: String) -> String {
        adventureID == AdventureID.primordial ? "gemmatch.seenChapterOutros" : "gemmatch.\(adventureID).seenChapterOutros"
    }

    private func loadAdventureProgress(_ adventureID: String) {
        let unlocked = UserDefaults.standard.integer(forKey: unlockedKey(for: adventureID))
        highestUnlockedByAdventure[adventureID] = max(1, unlocked == 0 ? 1 : unlocked)

        if let data = UserDefaults.standard.array(forKey: clearedKey(for: adventureID)) as? [Int] {
            clearedByAdventure[adventureID] = Set(data)
        } else {
            clearedByAdventure[adventureID] = []
        }

        if let stored = UserDefaults.standard.dictionary(forKey: starsKey(for: adventureID)) as? [String: Int] {
            var mapped: [Int: Int] = [:]
            for (key, value) in stored {
                if let id = Int(key) {
                    mapped[id] = min(3, max(0, value))
                }
            }
            starsByAdventure[adventureID] = mapped
        } else {
            starsByAdventure[adventureID] = [:]
        }

        if let intros = UserDefaults.standard.array(forKey: introsKey(for: adventureID)) as? [Int] {
            seenIntrosByAdventure[adventureID] = Set(intros)
        } else {
            seenIntrosByAdventure[adventureID] = []
        }

        if let outros = UserDefaults.standard.array(forKey: outrosKey(for: adventureID)) as? [Int] {
            seenOutrosByAdventure[adventureID] = Set(outros)
        } else {
            seenOutrosByAdventure[adventureID] = []
        }
    }

    private func persistUnlocked(for adventureID: String) {
        UserDefaults.standard.set(highestUnlockedByAdventure[adventureID] ?? 1, forKey: unlockedKey(for: adventureID))
    }

    private func persistCleared(for adventureID: String) {
        let cleared = clearedByAdventure[adventureID] ?? []
        UserDefaults.standard.set(Array(cleared).sorted(), forKey: clearedKey(for: adventureID))
    }

    private func persistStars(for adventureID: String) {
        var stored: [String: Int] = [:]
        for (id, stars) in starsByAdventure[adventureID] ?? [:] {
            stored[String(id)] = stars
        }
        UserDefaults.standard.set(stored, forKey: starsKey(for: adventureID))
    }

    private func persistIntros(for adventureID: String) {
        let seen = seenIntrosByAdventure[adventureID] ?? []
        UserDefaults.standard.set(Array(seen).sorted(), forKey: introsKey(for: adventureID))
    }

    private func persistOutros(for adventureID: String) {
        let seen = seenOutrosByAdventure[adventureID] ?? []
        UserDefaults.standard.set(Array(seen).sorted(), forKey: outrosKey(for: adventureID))
    }

    private func persistBoosters() {
        var stored: [String: Int] = [:]
        for kind in BoosterKind.allCases {
            stored[kind.rawValue] = boosterCounts[kind] ?? 0
        }
        UserDefaults.standard.set(stored, forKey: boostersKey)
    }

    private func persistLives() {
        UserDefaults.standard.set(lives, forKey: livesKey)
        if let lifeTimerStart {
            UserDefaults.standard.set(lifeTimerStart.timeIntervalSince1970, forKey: lifeTimerKey)
        } else {
            UserDefaults.standard.removeObject(forKey: lifeTimerKey)
        }
    }
}

enum StarRating {
    static func calculate(movesLeft: Int, maxMoves: Int) -> Int {
        guard maxMoves > 0 else { return 1 }
        let remainingRatio = Double(movesLeft) / Double(maxMoves)
        if remainingRatio >= 0.40 { return 3 }
        if remainingRatio >= 0.25 { return 2 }
        return 1
    }
}
