import Foundation
import Observation
import UIKit

@Observable
@MainActor
final class Match3Game {
    let rows = 8
    let cols = 8

    private(set) var level: LevelDefinition
    private(set) var tiles: [GemTile] = []
    private(set) var obstacles: [[CellObstacle]] = []
    private(set) var score = 0
    private(set) var collectedCount = 0
    private(set) var movesLeft = 0
    private(set) var selected: GridPosition?
    private(set) var isBusy = false
    private(set) var clearingIDs: Set<UUID> = []
    private(set) var lastMessage: String?
    private(set) var isWon = false
    private(set) var isLost = false
    private(set) var earnedStars = 0
    /// True after the player spends a move or uses a board booster — quitting then costs a life.
    private(set) var hasStartedAttempt = false
    /// True while the board is being reshuffled after a deadlock.
    private(set) var isReshuffling = false
    /// Positions highlighted as an idle move hint (the pair to swap).
    private(set) var hintPositions: Set<GridPosition> = []
    /// Cells involved in the latest invalid swap. Presentation only; cleared when the reject window ends.
    private(set) var rejectedPositions: Set<GridPosition> = []
    /// Increments on every invalid swap so repeating the same cells still retriggers the shake.
    private(set) var rejectionToken = 0
    /// Fall distance in cells for gems created by the latest cascade refill. Empty outside cascades.
    private(set) var lastSpawnFallCells: [UUID: Int] = [:]
    /// Cascade refill gems that should fade in because their segment sits under a stone.
    private(set) var lastSpawnFadeIDs: Set<UUID> = []
    /// Increments on every cascade refill so the board can start the insertion transition.
    private(set) var lastSpawnToken = 0
    /// Gems that became stripe or bomb in the latest special-creating cascade step.
    private(set) var lastCreatedSpecialIDs: Set<UUID> = []
    /// Increments on every special creation so the board can play the birth effect.
    private(set) var lastCreatedSpecialToken = 0
    /// Specials that fired in the latest `expandSpecialClears` batch, including chain reactions.
    private(set) var lastActivatedSpecials: [SpecialActivationEvent] = []
    /// Increments on every activation batch so the board can play the clear-shape effect.
    private(set) var lastActivatedSpecialToken = 0
    /// Obstacle hits from the latest `applyObstacleHits` batch.
    private(set) var lastObstacleHits: [ObstacleHitEvent] = []
    /// Increments on every obstacle-hit batch so the board can play the cell effect.
    private(set) var lastObstacleHitToken = 0
    /// Combo multiplier of the latest resolved cascade step. Zero before the first cascade.
    private(set) var lastCascadeCombo = 0
    /// Points awarded by the latest resolved cascade step.
    private(set) var lastCascadePoints = 0
    /// Increments on every resolved cascade step so the board can show combo and points.
    private(set) var lastCascadeToken = 0
    /// Increments on every `startLevel` / `restart` so the board can play the deal-in.
    private(set) var boardEntranceToken = 0
    /// Full deal from the map or next level; abbreviated deal on replay of the same level.
    private(set) var boardEntranceKind: BoardEntranceKind = .none
    /// True until the board reports the deal-in finished or skipped. Testing installs stay false.
    private(set) var awaitsBoardEntrance = false

    private var board: [[UUID?]] = []
    private var idleHintTask: Task<Void, Never>?
    private static let idleHintDelayNanoseconds: UInt64 = 5_000_000_000
    /// Tests skip swap/cascade sleeps so board logic can run immediately.
    var skipsPresentationDelays = false
    /// Test-only cascade refill kinds, consumed in spawn order. Empty keeps `GemKind.random()`.
    var refillKindsForTesting: [GemKind] = []
    /// Test-only reshuffle seed. Nil keeps system randomness in play.
    private var shuffleRNGForTesting: SeededGenerator?

    var progress: Double {
        switch level.goal {
        case .reachScore(let target):
            return min(1, Double(score) / Double(max(target, 1)))
        case .collect(_, let count):
            return min(1, Double(collectedCount) / Double(max(count, 1)))
        }
    }

    var objectiveValueText: String {
        switch level.goal {
        case .reachScore(let target):
            return "\(score)/\(target)"
        case .collect(_, let count):
            return "\(collectedCount)/\(count)"
        }
    }

    var objectiveTitle: String {
        switch level.goal {
        case .reachScore:
            return L10n.tr("game.score")
        case .collect(let kind, _):
            return kind.displayName
        }
    }

    var isScoreGoal: Bool {
        if case .reachScore = level.goal { return true }
        return false
    }

    var collectGemKind: GemKind? {
        if case .collect(let kind, _) = level.goal { return kind }
        return nil
    }

    /// How far the current attempt still is from the goal. Nil when the goal is already met.
    var remainingObjectiveCount: Int? {
        switch level.goal {
        case .reachScore(let target):
            let remaining = target - score
            return remaining > 0 ? remaining : nil
        case .collect(_, let count):
            let remaining = count - collectedCount
            return remaining > 0 ? remaining : nil
        }
    }

    /// Localized remainder for the loss screen. Nil when a remainder would not be meaningful.
    var remainingObjectiveText: String? {
        guard let remaining = remainingObjectiveCount else { return nil }
        switch level.goal {
        case .reachScore:
            return L10n.trf("game.remaining_points", remaining)
        case .collect(let kind, _):
            return L10n.trf("game.remaining_gems", remaining, kind.displayName.lowercased())
        }
    }

    init(level: LevelDefinition) {
        self.level = level
        startLevel(level)
    }

    func startLevel(_ level: LevelDefinition) {
        startLevel(level, entrance: .full)
    }

    func startLevel(_ level: LevelDefinition, entrance: BoardEntranceKind) {
        cancelIdleHintTimer()
        self.level = level
        score = 0
        collectedCount = 0
        movesLeft = level.moves
        selected = nil
        isBusy = false
        clearingIDs = []
        lastMessage = nil
        isWon = false
        isLost = false
        earnedStars = 0
        hasStartedAttempt = false
        isReshuffling = false
        hintPositions = []
        clearInvalidSwapRejection()
        rejectionToken = 0
        clearCascadeSpawnMotion()
        clearCreatedSpecialMotion()
        clearActivatedSpecialMotion()
        clearObstacleHitMotion()
        clearCascadeComboMotion()
        tiles = []
        board = Array(repeating: Array(repeating: nil, count: cols), count: rows)
        obstacles = Array(repeating: Array(repeating: .none, count: cols), count: rows)
        fillBoard()
        beginBoardEntrance(entrance)
    }

    private func markAttemptStarted() {
        hasStartedAttempt = true
    }

    private func spendMove() {
        movesLeft -= 1
        markAttemptStarted()
    }

    func restart() {
        startLevel(level, entrance: .abbreviated)
    }

    /// Called by the board when the deal-in finishes or the player skips it.
    func completeBoardEntrance() {
        guard awaitsBoardEntrance else { return }
        awaitsBoardEntrance = false
        scheduleIdleHint()
    }

    private func beginBoardEntrance(_ entrance: BoardEntranceKind) {
        selected = nil
        hintPositions = []
        cancelIdleHintTimer()
        if entrance == .none {
            awaitsBoardEntrance = false
            boardEntranceKind = .none
            scheduleIdleHint()
            return
        }
        boardEntranceToken += 1
        boardEntranceKind = entrance
        awaitsBoardEntrance = true
    }

    func obstacle(at position: GridPosition) -> CellObstacle {
        guard isValid(position) else { return .none }
        return obstacles[position.row][position.col]
    }

    // MARK: - Boosters

    @discardableResult
    func applyExtraMoves(count: Int = 5) -> Bool {
        guard !isBusy, !isWon, !isReshuffling, !awaitsBoardEntrance else { return false }
        clearHintAndRescheduleIdle()
        movesLeft += count
        if isLost { isLost = false }
        lastMessage = count == AdMobConfig.extraMovesReward
            ? L10n.tr("game.msg.extra_moves_ad")
            : L10n.tr("game.msg.extra_moves")
        GameFeedback.match(combo: 2, createdSpecial: false)
        return true
    }

    func applyBombPack() async -> Bool {
        guard !isBusy, !isWon, !isReshuffling, !awaitsBoardEntrance else { return false }
        clearHintAndRescheduleIdle()
        isBusy = true
        defer {
            isBusy = false
            scheduleIdleHint()
        }
        if isLost { isLost = false }

        var candidates = tiles.filter { tile in
            tile.special == .none && !obstacle(at: tile.position).blocksSwap
        }
        if candidates.count < 5 {
            candidates = tiles.filter { !obstacle(at: $0.position).isStone }
        }
        let picked = Array(candidates.shuffled().prefix(5))
        guard !picked.isEmpty else { return false }

        for tile in picked {
            if let idx = index(of: tile.id) {
                tiles[idx].special = .bomb
            }
        }
        markAttemptStarted()
        lastMessage = L10n.tr("game.msg.bombs_ready")
        GameFeedback.match(combo: 2, createdSpecial: true)
        await pause(milliseconds: 280)

        var clearIDs = Set(picked.map(\.id))
        clearIDs = expandSpecialClears(clearIDs)
        await resolveCascades(clearIDs: clearIDs, preferredSpawn: nil, createSpecials: false)
        await ensurePlayableBoardWithNotice()
        evaluateEndState()
        return true
    }

    func applyColorBlast(kind: GemKind) async -> Bool {
        guard !isBusy, !isWon, !isReshuffling, !awaitsBoardEntrance else { return false }
        clearHintAndRescheduleIdle()
        isBusy = true
        defer {
            isBusy = false
            scheduleIdleHint()
        }
        if isLost { isLost = false }

        let targets = Set(tiles.filter { $0.kind == kind }.map(\.id))
        guard !targets.isEmpty else {
            lastMessage = L10n.trf("game.msg.no_gem_color", kind.displayName.lowercased())
            await pause(milliseconds: 400)
            lastMessage = nil
            return false
        }

        markAttemptStarted()
        lastMessage = L10n.trf("game.msg.clear_color", kind.displayName.lowercased())
        GameFeedback.match(combo: 3, createdSpecial: true)
        let clearIDs = expandSpecialClears(targets)
        await resolveCascades(clearIDs: clearIDs, preferredSpawn: nil, createSpecials: false)
        await ensurePlayableBoardWithNotice()
        evaluateEndState()
        return true
    }

    func tap(at position: GridPosition) {
        guard !isBusy, !isWon, !isLost, !isReshuffling, !awaitsBoardEntrance else { return }
        guard isValid(position), canSelect(position) else { return }
        clearHintAndRescheduleIdle()

        if let selected {
            if selected == position {
                self.selected = nil
                return
            }
            if areAdjacent(selected, position), canSwap(selected, position) {
                self.selected = nil
                Task { await performSwap(from: selected, to: position) }
            } else if canSelect(position) {
                self.selected = position
                GameFeedback.select()
            }
        } else {
            self.selected = position
            GameFeedback.select()
        }
    }

    @discardableResult
    func swipe(from position: GridPosition, direction: SwipeDirection) -> Bool {
        guard !isBusy, !isWon, !isLost, !isReshuffling, !awaitsBoardEntrance else { return false }
        let destination = position.neighbor(in: direction)
        guard isValid(destination), canSwap(position, destination) else { return false }
        clearHintAndRescheduleIdle()
        selected = nil
        Task { await performSwap(from: position, to: destination) }
        return true
    }

    /// Physical swap allowance for drag preview. Reuses the same adjacency and obstacle rules as swipe.
    func canSwap(from position: GridPosition, direction: SwipeDirection) -> Bool {
        guard isValid(position) else { return false }
        let destination = position.neighbor(in: direction)
        guard isValid(destination) else { return false }
        return canSwap(position, destination)
    }

    // MARK: - Board helpers

    private func isValid(_ position: GridPosition) -> Bool {
        position.row >= 0 && position.row < rows && position.col >= 0 && position.col < cols
    }

    private func areAdjacent(_ a: GridPosition, _ b: GridPosition) -> Bool {
        abs(a.row - b.row) + abs(a.col - b.col) == 1
    }

    private func canSelect(_ position: GridPosition) -> Bool {
        guard board[position.row][position.col] != nil else { return false }
        return !obstacles[position.row][position.col].isStone
    }

    private func canSwap(_ a: GridPosition, _ b: GridPosition) -> Bool {
        guard canSelect(a), canSelect(b) else { return false }
        guard !obstacles[a.row][a.col].blocksSwap else { return false }
        guard !obstacles[b.row][b.col].blocksSwap else { return false }
        return areAdjacent(a, b)
    }

    private func tile(at position: GridPosition) -> GemTile? {
        guard let id = board[position.row][position.col] else { return nil }
        return tiles.first { $0.id == id }
    }

    private func index(of id: UUID) -> Int? {
        tiles.firstIndex { $0.id == id }
    }

    private func fillBoard() {
        let layout = level.boardLayout
        for row in 0..<rows {
            for col in 0..<cols {
                let position = GridPosition(row: row, col: col)
                if let cell = layout?[row, col], cell == .stone {
                    obstacles[row][col] = .stone(remaining: 2)
                    board[row][col] = nil
                    continue
                }

                var kind = GemKind.random()
                var attempts = 0
                while wouldCreateMatch(kind: kind, at: position), attempts < 20 {
                    kind = GemKind.random()
                    attempts += 1
                }
                let gem = GemTile(kind: kind, position: position)
                tiles.append(gem)
                board[row][col] = gem.id

                if let cell = layout?[row, col] {
                    switch cell {
                    case .ice:
                        obstacles[row][col] = .ice(remaining: 2)
                    case .chain:
                        obstacles[row][col] = .chain
                    case .stone:
                        break
                    }
                }
            }
        }
        ensurePlayableBoardQuietly()
    }

    // MARK: - Deadlock / reshuffle

    /// After initial fill (no toast): reshuffle until at least one move exists.
    private func ensurePlayableBoardQuietly() {
        var attempts = 0
        while !hasAvailableMove() && attempts < 40 {
            reshuffleKinds(avoidingMatches: true)
            attempts += 1
        }
    }

    /// After cascades: show a clear notice, then reshuffle if stuck.
    private func ensurePlayableBoardWithNotice() async {
        guard !isWon, !isLost, movesLeft > 0, !goalSatisfied else { return }
        guard !hasAvailableMove() else { return }

        cancelIdleHintTimer()
        hintPositions = []
        isBusy = true
        isReshuffling = true
        lastMessage = L10n.tr("game.msg.reshuffle")
        GameFeedback.invalidMove()

        // Let the player read the message before tiles change.
        await pause(milliseconds: 1_100)

        var attempts = 0
        while !hasAvailableMove() && attempts < 50 {
            reshuffleKinds(avoidingMatches: true)
            attempts += 1
            if attempts == 1 {
                GameFeedback.select()
            }
            await pause(milliseconds: 120)
        }

        await pause(milliseconds: 650)
        isReshuffling = false
        lastMessage = nil
        // Keep isBusy true if the caller still owns the turn; otherwise release.
        // Callers that set isBusy themselves will clear it in their defer.
        scheduleIdleHint()
    }

    private func hasAvailableMove() -> Bool {
        for row in 0..<rows {
            for col in 0..<cols {
                let a = GridPosition(row: row, col: col)
                guard canSelect(a) else { continue }
                for (dr, dc) in [(0, 1), (1, 0)] {
                    let b = GridPosition(row: row + dr, col: col + dc)
                    guard isValid(b), canSwap(a, b) else { continue }
                    if swapWouldBeUseful(a, b) { return true }
                }
            }
        }
        return false
    }

    private func swapWouldBeUseful(_ a: GridPosition, _ b: GridPosition) -> Bool {
        let specialA = tile(at: a)?.special ?? .none
        let specialB = tile(at: b)?.special ?? .none
        if specialA != .none || specialB != .none { return true }
        return swapWouldCreateMatch(a, b)
    }

    private func swapWouldCreateMatch(_ a: GridPosition, _ b: GridPosition) -> Bool {
        guard let kindA = tile(at: a)?.kind, let kindB = tile(at: b)?.kind else { return false }
        var kinds: [[GemKind?]] = Array(
            repeating: Array(repeating: nil, count: cols),
            count: rows
        )
        for tile in tiles {
            kinds[tile.position.row][tile.position.col] = tile.kind
        }
        kinds[a.row][a.col] = kindB
        kinds[b.row][b.col] = kindA
        return hasMatch(at: a, in: kinds) || hasMatch(at: b, in: kinds)
    }

    private func hasMatch(at position: GridPosition, in kinds: [[GemKind?]]) -> Bool {
        guard let kind = kinds[position.row][position.col] else { return false }

        var horizontal = 1
        var c = position.col - 1
        while c >= 0, kinds[position.row][c] == kind { horizontal += 1; c -= 1 }
        c = position.col + 1
        while c < cols, kinds[position.row][c] == kind { horizontal += 1; c += 1 }
        if horizontal >= 3 { return true }

        var vertical = 1
        var r = position.row - 1
        while r >= 0, kinds[r][position.col] == kind { vertical += 1; r -= 1 }
        r = position.row + 1
        while r < rows, kinds[r][position.col] == kind { vertical += 1; r += 1 }
        return vertical >= 3
    }

    // MARK: - Idle hints

    private func clearHintAndRescheduleIdle() {
        hintPositions = []
        scheduleIdleHint()
    }

    private func cancelIdleHintTimer() {
        idleHintTask?.cancel()
        idleHintTask = nil
    }

    private func scheduleIdleHint() {
        cancelIdleHintTimer()
        guard !isBusy, !isWon, !isLost, !isReshuffling, !awaitsBoardEntrance, movesLeft > 0 else { return }

        idleHintTask = Task { @MainActor [weak self] in
            try? await Task.sleep(nanoseconds: Self.idleHintDelayNanoseconds)
            guard !Task.isCancelled, let self else { return }
            self.presentIdleHintIfNeeded()
        }
    }

    private func presentIdleHintIfNeeded() {
        guard !isBusy, !isWon, !isLost, !isReshuffling, !awaitsBoardEntrance, movesLeft > 0 else { return }
        guard let positions = findHintPositions() else { return }
        hintPositions = positions
    }

    /// The two tiles the player should swap — never the whole resulting match.
    private func findHintPositions() -> Set<GridPosition>? {
        var specialFallback: Set<GridPosition>?

        for row in 0..<rows {
            for col in 0..<cols {
                let a = GridPosition(row: row, col: col)
                guard canSelect(a) else { continue }
                for (dr, dc) in [(0, 1), (1, 0)] {
                    let b = GridPosition(row: row + dr, col: col + dc)
                    guard isValid(b), canSwap(a, b) else { continue }

                    // Prefer a normal match-creating swap (clearest hint).
                    if swapWouldCreateMatch(a, b) {
                        return [a, b]
                    }

                    // Fall back to activating a special only if no match swap exists.
                    let specialA = tile(at: a)?.special ?? .none
                    let specialB = tile(at: b)?.special ?? .none
                    if specialFallback == nil, specialA != .none || specialB != .none {
                        specialFallback = [a, b]
                    }
                }
            }
        }
        return specialFallback
    }

    private func matchingPositionsAfterSwap(_ a: GridPosition, _ b: GridPosition) -> Set<GridPosition>? {
        guard let kindA = tile(at: a)?.kind, let kindB = tile(at: b)?.kind else { return nil }
        var kinds: [[GemKind?]] = Array(
            repeating: Array(repeating: nil, count: cols),
            count: rows
        )
        for tile in tiles {
            kinds[tile.position.row][tile.position.col] = tile.kind
        }
        kinds[a.row][a.col] = kindB
        kinds[b.row][b.col] = kindA

        var matched: Set<GridPosition> = []
        matched.formUnion(runPositions(containing: a, in: kinds))
        matched.formUnion(runPositions(containing: b, in: kinds))
        return matched.isEmpty ? nil : matched
    }

    private func runPositions(containing position: GridPosition, in kinds: [[GemKind?]]) -> Set<GridPosition> {
        guard let kind = kinds[position.row][position.col] else { return [] }
        var result: Set<GridPosition> = []

        var horizontal: [GridPosition] = [position]
        var c = position.col - 1
        while c >= 0, kinds[position.row][c] == kind {
            horizontal.append(GridPosition(row: position.row, col: c))
            c -= 1
        }
        c = position.col + 1
        while c < cols, kinds[position.row][c] == kind {
            horizontal.append(GridPosition(row: position.row, col: c))
            c += 1
        }
        if horizontal.count >= 3 {
            result.formUnion(horizontal)
        }

        var vertical: [GridPosition] = [position]
        var r = position.row - 1
        while r >= 0, kinds[r][position.col] == kind {
            vertical.append(GridPosition(row: r, col: position.col))
            r -= 1
        }
        r = position.row + 1
        while r < rows, kinds[r][position.col] == kind {
            vertical.append(GridPosition(row: r, col: position.col))
            r += 1
        }
        if vertical.count >= 3 {
            result.formUnion(vertical)
        }

        return result
    }

    private func reshuffleKinds(avoidingMatches: Bool) {
        let order = shuffledTileIndicesForReshuffle()
        var newKinds = order.map { tiles[$0].kind }
        shuffleGemKindsForReshuffle(&newKinds)

        if avoidingMatches {
            for attempt in 0..<30 {
                var ok = true
                var trial = tiles
                for (offset, tileIndex) in order.enumerated() {
                    trial[tileIndex].kind = newKinds[offset]
                }
                // Build temporary board kinds by position
                var kinds: [[GemKind?]] = Array(
                    repeating: Array(repeating: nil, count: cols),
                    count: rows
                )
                for tile in trial {
                    kinds[tile.position.row][tile.position.col] = tile.kind
                }
                for tile in trial {
                    if hasMatch(at: tile.position, in: kinds) {
                        ok = false
                        break
                    }
                }
                if ok {
                    for (offset, tileIndex) in order.enumerated() {
                        tiles[tileIndex].kind = newKinds[offset]
                    }
                    return
                }
                shuffleGemKindsForReshuffle(&newKinds)
                _ = attempt
            }
        }

        for (offset, tileIndex) in order.enumerated() {
            tiles[tileIndex].kind = newKinds[offset]
        }
    }

    /// Play keeps `shuffled()`; tests may pin the same permutation sequence.
    private func shuffledTileIndicesForReshuffle() -> [Int] {
        guard var rng = shuffleRNGForTesting else {
            return tiles.indices.shuffled()
        }
        let order = tiles.indices.shuffled(using: &rng)
        shuffleRNGForTesting = rng
        return order
    }

    private func shuffleGemKindsForReshuffle(_ kinds: inout [GemKind]) {
        guard var rng = shuffleRNGForTesting else {
            kinds.shuffle()
            return
        }
        kinds.shuffle(using: &rng)
        shuffleRNGForTesting = rng
    }

    private func wouldCreateMatch(kind: GemKind, at position: GridPosition) -> Bool {
        if position.col >= 2 {
            let left1 = matchableKind(at: GridPosition(row: position.row, col: position.col - 1))
            let left2 = matchableKind(at: GridPosition(row: position.row, col: position.col - 2))
            if left1 == kind && left2 == kind { return true }
        }
        if position.row >= 2 {
            let up1 = matchableKind(at: GridPosition(row: position.row - 1, col: position.col))
            let up2 = matchableKind(at: GridPosition(row: position.row - 2, col: position.col))
            if up1 == kind && up2 == kind { return true }
        }
        return false
    }

    private func matchableKind(at position: GridPosition) -> GemKind? {
        guard isValid(position), !obstacles[position.row][position.col].isStone else { return nil }
        return tile(at: position)?.kind
    }

    // MARK: - Swap & cascade

    private func performSwap(from: GridPosition, to: GridPosition) async {
        isBusy = true
        cancelIdleHintTimer()
        defer {
            isBusy = false
            clearInvalidSwapRejection()
            if !isWon && !isLost {
                scheduleIdleHint()
            }
        }

        let fromSpecial = tile(at: from)?.special ?? .none
        let toSpecial = tile(at: to)?.special ?? .none

        swapTiles(from, to)
        await pause(milliseconds: 160)

        if fromSpecial != .none && toSpecial != .none {
            spendMove()
            var clearIDs = Set<UUID>()
            if let a = board[to.row][to.col] { clearIDs.insert(a) }
            if let b = board[from.row][from.col] { clearIDs.insert(b) }

            let bothStripes = fromSpecial.isStripe && toSpecial.isStripe
            let bothBombs = fromSpecial == .bomb && toSpecial == .bomb

            if bothBombs {
                clearIDs = Set(allClearableGemIDs())
                lastMessage = L10n.tr("game.msg.total_blast")
                GameFeedback.specialCombo()
            } else if bothStripes {
                clearIDs.formUnion(idsInRow(from.row))
                clearIDs.formUnion(idsInRow(to.row))
                clearIDs.formUnion(idsInCol(from.col))
                clearIDs.formUnion(idsInCol(to.col))
                clearIDs = expandSpecialClears(clearIDs)
                lastMessage = L10n.tr("game.msg.cross_blast")
                GameFeedback.specialCombo()
            } else {
                clearIDs = expandSpecialClears(clearIDs)
            }

            await resolveCascades(clearIDs: clearIDs, preferredSpawn: to, createSpecials: false)
            await ensurePlayableBoardWithNotice()
            evaluateEndState()
            return
        }

        let runs = findMatchRuns()
        if runs.isEmpty {
            let movedSpecial = tile(at: to)?.special ?? .none
            if movedSpecial != .none, let id = board[to.row][to.col] {
                spendMove()
                let clearIDs = expandSpecialClears([id])
                await resolveCascades(clearIDs: clearIDs, preferredSpawn: to, createSpecials: false)
                await ensurePlayableBoardWithNotice()
                evaluateEndState()
                return
            }

            swapTiles(from, to)
            let rejectMessage = L10n.tr("game.msg.no_match")
            rejectedPositions = [from, to]
            rejectionToken += 1
            lastMessage = rejectMessage
            GameFeedback.invalidMove()
            await pause(milliseconds: MotionPolicy.invalidSwapRejectMilliseconds)
            if lastMessage == rejectMessage {
                lastMessage = nil
            }
            clearInvalidSwapRejection()
            return
        }

        spendMove()
        var clearIDs = Set(runs.flatMap(\.ids))
        clearIDs = expandSpecialClears(clearIDs)
        await resolveCascades(clearIDs: clearIDs, preferredSpawn: to, createSpecials: true, matchRuns: runs)
        await ensurePlayableBoardWithNotice()
        evaluateEndState()
    }

    private func swapTiles(_ a: GridPosition, _ b: GridPosition) {
        guard let idA = board[a.row][a.col], let idB = board[b.row][b.col] else { return }
        board[a.row][a.col] = idB
        board[b.row][b.col] = idA

        let obsA = obstacles[a.row][a.col]
        let obsB = obstacles[b.row][b.col]
        // Ice moves with gem; chain/stone shouldn't be swappable
        obstacles[a.row][a.col] = obsB
        obstacles[b.row][b.col] = obsA

        if let indexA = index(of: idA) {
            tiles[indexA].position = b
        }
        if let indexB = index(of: idB) {
            tiles[indexB].position = a
        }
    }

    private func resolveCascades(
        clearIDs: Set<UUID>,
        preferredSpawn: GridPosition?,
        createSpecials: Bool,
        matchRuns: [MatchRun] = []
    ) async {
        var pending = clearIDs
        var combo = 1
        var runsForSpecials = matchRuns
        var spawnHint = preferredSpawn
        var allowSpecialCreation = createSpecials

        while !pending.isEmpty {
            var toRemove = pending
            var createdSpecialMessage: String?

            if allowSpecialCreation {
                let plans = specialPlans(from: runsForSpecials, preferred: spawnHint, excluding: [])
                var createdSpecialIDs: Set<UUID> = []
                for plan in plans {
                    toRemove.remove(plan.keepID)
                    if let idx = index(of: plan.keepID) {
                        tiles[idx].special = plan.special
                        createdSpecialMessage = plan.special.label
                        createdSpecialIDs.insert(plan.keepID)
                    }
                }
                if !createdSpecialIDs.isEmpty {
                    lastCreatedSpecialIDs = createdSpecialIDs
                    lastCreatedSpecialToken += 1
                }
            }

            let hitPositions = positions(for: toRemove)
            let colorMatchedIDs = Set(runsForSpecials.flatMap(\.ids))
            applyObstacleHits(
                clearIDs: &toRemove,
                hitPositions: hitPositions,
                colorMatchedIDs: colorMatchedIDs
            )

            registerCollections(for: toRemove)

            clearingIDs = toRemove
            let points = max(toRemove.count, hitPositions.count) * 50 * combo
            score += points
            lastCascadeCombo = combo
            lastCascadePoints = points
            lastCascadeToken += 1

            if let createdSpecialMessage {
                lastMessage = L10n.trf("game.msg.special_points", createdSpecialMessage, points)
            } else if combo > 1 {
                lastMessage = L10n.trf("game.msg.combo", combo, points)
            } else {
                lastMessage = L10n.trf("game.msg.points", points)
            }

            GameFeedback.match(combo: combo, createdSpecial: createdSpecialMessage != nil)
            await pause(
                milliseconds: MotionPolicy.cascadeClearingPauseMilliseconds(
                    combo: combo,
                    reduceMotion: cascadeReduceMotionEnabled
                )
            )

            remove(ids: toRemove)
            clearingIDs = []

            if goalSatisfied {
                lastMessage = nil
                return
            }

            let gravityFallCells = applyGravity()
            let spawnFallCells = spawnNewGems()
            await pause(
                milliseconds: MotionPolicy.cascadeFallPauseMilliseconds(
                    distance: max(gravityFallCells, spawnFallCells),
                    combo: combo,
                    reduceMotion: cascadeReduceMotionEnabled
                )
            )

            runsForSpecials = findMatchRuns()
            if runsForSpecials.isEmpty {
                pending = []
            } else {
                pending = expandSpecialClears(Set(runsForSpecials.flatMap(\.ids)))
            }

            spawnHint = nil
            allowSpecialCreation = true
            combo += 1
        }
    }

    private func positions(for ids: Set<UUID>) -> Set<GridPosition> {
        Set(tiles.filter { ids.contains($0.id) }.map(\.position))
    }

    /// Ice: absorb hit and keep gem when cleared.
    /// Chain: breaks only if the chained gem is part of a real color match (3+);
    /// specials alone cannot break a chain. Adjacent stones take damage.
    private func applyObstacleHits(
        clearIDs: inout Set<UUID>,
        hitPositions: Set<GridPosition>,
        colorMatchedIDs: Set<UUID>
    ) {
        var protected: Set<UUID> = []
        var hits: [ObstacleHitEvent] = []

        // Break chains only for gems that belong to an actual color match run.
        for id in colorMatchedIDs {
            guard let tile = tiles.first(where: { $0.id == id }) else { continue }
            let r = tile.position.row
            let c = tile.position.col
            if case .chain = obstacles[r][c] {
                obstacles[r][c] = .none
                protected.insert(id)
                hits.append(
                    ObstacleHitEvent(position: tile.position, kind: .chain, outcome: .broken)
                )
            }
        }

        for id in clearIDs {
            guard let tile = tiles.first(where: { $0.id == id }) else { continue }
            let r = tile.position.row
            let c = tile.position.col
            switch obstacles[r][c] {
            case .ice(let remaining):
                let next = remaining - 1
                obstacles[r][c] = next <= 0 ? .none : .ice(remaining: next)
                protected.insert(id)
                hits.append(
                    ObstacleHitEvent(
                        position: tile.position,
                        kind: .ice,
                        outcome: next <= 0 ? .broken : .damaged
                    )
                )
            case .chain:
                // Still chained (not color-matched): survive special clears.
                protected.insert(id)
                hits.append(
                    ObstacleHitEvent(position: tile.position, kind: .chain, outcome: .resisted)
                )
            case .none, .stone:
                break
            }
        }

        clearIDs.subtract(protected)

        var stoneHits: Set<GridPosition> = []
        for pos in hitPositions {
            for dr in -1...1 {
                for dc in -1...1 where abs(dr) + abs(dc) == 1 {
                    let n = GridPosition(row: pos.row + dr, col: pos.col + dc)
                    guard isValid(n), case .stone = obstacles[n.row][n.col] else { continue }
                    stoneHits.insert(n)
                }
            }
        }

        for pos in stoneHits {
            if case .stone(let remaining) = obstacles[pos.row][pos.col] {
                let next = remaining - 1
                if next <= 0 {
                    obstacles[pos.row][pos.col] = .none
                } else {
                    obstacles[pos.row][pos.col] = .stone(remaining: next)
                }
                hits.append(
                    ObstacleHitEvent(
                        position: pos,
                        kind: .stone,
                        outcome: next <= 0 ? .destroyed : .damaged
                    )
                )
            }
        }

        publishObstacleHits(hits)
    }

    /// A batch with no obstacle hits leaves the previous list and token untouched.
    private func publishObstacleHits(_ hits: [ObstacleHitEvent]) {
        guard !hits.isEmpty else { return }
        lastObstacleHits = hits
        lastObstacleHitToken += 1
    }

    private func registerCollections(for ids: Set<UUID>) {
        guard case .collect(let kind, _) = level.goal else { return }
        let gained = tiles.reduce(into: 0) { partial, tile in
            if ids.contains(tile.id), tile.kind == kind {
                partial += 1
            }
        }
        collectedCount += gained
    }

    private var goalSatisfied: Bool {
        switch level.goal {
        case .reachScore(let target):
            return score >= target
        case .collect(_, let count):
            return collectedCount >= count
        }
    }

    private struct SpecialPlan {
        let keepID: UUID
        let special: GemSpecial
    }

    private func specialPlans(
        from runs: [MatchRun],
        preferred: GridPosition?,
        excluding: Set<UUID>
    ) -> [SpecialPlan] {
        var usedIDs: Set<UUID> = excluding
        var plans: [SpecialPlan] = []
        let sorted = runs.sorted { $0.count > $1.count }
        for run in sorted where run.count >= 4 {
            guard let keepID = chooseKeepID(in: run, preferred: preferred, used: usedIDs) else { continue }
            let special: GemSpecial = run.count >= 5 ? .bomb : (run.isHorizontal ? .stripeCol : .stripeRow)
            plans.append(SpecialPlan(keepID: keepID, special: special))
            usedIDs.insert(keepID)
        }
        return plans
    }

    private func chooseKeepID(in run: MatchRun, preferred: GridPosition?, used: Set<UUID>) -> UUID? {
        if let preferred,
           let index = run.positions.firstIndex(of: preferred),
           !used.contains(run.ids[index]) {
            return run.ids[index]
        }
        let middle = run.ids.count / 2
        if !used.contains(run.ids[middle]) {
            return run.ids[middle]
        }
        return run.ids.first { !used.contains($0) }
    }

    private func expandSpecialClears(_ initial: Set<UUID>) -> Set<UUID> {
        var result = initial
        var queue = Array(initial)
        var activations: [SpecialActivationEvent] = []
        var activatedIDs: Set<UUID> = []

        while let id = queue.popLast() {
            guard let tile = tiles.first(where: { $0.id == id }) else { continue }
            let extras: [UUID]
            switch tile.special {
            case .none:
                continue
            case .stripeRow:
                extras = idsInRow(tile.position.row)
            case .stripeCol:
                extras = idsInCol(tile.position.col)
            case .bomb:
                extras = idsInBomb(around: tile.position)
            }
            if activatedIDs.insert(id).inserted {
                activations.append(
                    SpecialActivationEvent(
                        position: tile.position,
                        special: tile.special,
                        kind: tile.kind
                    )
                )
            }
            for extra in extras where !result.contains(extra) {
                result.insert(extra)
                queue.append(extra)
            }
        }
        publishSpecialActivations(activations)
        return result
    }

    /// A batch with no activations leaves the previous list and token untouched.
    private func publishSpecialActivations(_ activations: [SpecialActivationEvent]) {
        guard !activations.isEmpty else { return }
        lastActivatedSpecials = activations
        lastActivatedSpecialToken += 1
    }

    private func idsInRow(_ row: Int) -> [UUID] {
        (0..<cols).compactMap { col in
            guard !obstacles[row][col].isStone else { return nil }
            return board[row][col]
        }
    }

    private func idsInCol(_ col: Int) -> [UUID] {
        (0..<rows).compactMap { row in
            guard !obstacles[row][col].isStone else { return nil }
            return board[row][col]
        }
    }

    private func idsInBomb(around center: GridPosition) -> [UUID] {
        var ids: [UUID] = []
        for row in (center.row - 1)...(center.row + 1) {
            for col in (center.col - 1)...(center.col + 1) {
                let position = GridPosition(row: row, col: col)
                guard isValid(position), !obstacles[row][col].isStone, let id = board[row][col] else { continue }
                ids.append(id)
            }
        }
        return ids
    }

    private func allClearableGemIDs() -> [UUID] {
        tiles.compactMap { tile in
            obstacles[tile.position.row][tile.position.col].isStone ? nil : tile.id
        }
    }

    private func remove(ids: Set<UUID>) {
        for id in ids {
            if let tile = tiles.first(where: { $0.id == id }) {
                board[tile.position.row][tile.position.col] = nil
                // Keep ice/chain cleared already; don't clear stone here
                if !obstacles[tile.position.row][tile.position.col].isStone {
                    // gem gone; ice/chain already handled
                }
            }
        }
        tiles.removeAll { ids.contains($0.id) }
    }

    /// Returns the longest fall, in cells, among gems that were already on the board.
    @discardableResult
    private func applyGravity() -> Int {
        var maxFallCells = 0
        for col in 0..<cols {
            var stack: [(id: UUID, obstacle: CellObstacle, fromRow: Int)] = []
            for row in stride(from: rows - 1, through: 0, by: -1) {
                if obstacles[row][col].isStone { continue }
                if let id = board[row][col] {
                    // Ice and chain stay attached to the gem while falling.
                    let carried: CellObstacle
                    switch obstacles[row][col] {
                    case .ice, .chain:
                        carried = obstacles[row][col]
                    case .none, .stone:
                        carried = .none
                    }
                    stack.append((id, carried, row))
                    board[row][col] = nil
                    obstacles[row][col] = .none
                }
            }

            var writeRow = rows - 1
            var indexInStack = 0
            while writeRow >= 0 && indexInStack < stack.count {
                if obstacles[writeRow][col].isStone {
                    writeRow -= 1
                    continue
                }
                let entry = stack[indexInStack]
                board[writeRow][col] = entry.id
                obstacles[writeRow][col] = entry.obstacle
                if let idx = index(of: entry.id) {
                    tiles[idx].position = GridPosition(row: writeRow, col: col)
                }
                maxFallCells = max(maxFallCells, writeRow - entry.fromRow)
                indexInStack += 1
                writeRow -= 1
            }
        }
        return maxFallCells
    }

    /// Returns the longest fall, in cells, among gems created by this refill.
    @discardableResult
    private func spawnNewGems() -> Int {
        var fallCellsAt = Array(repeating: Array(repeating: 0, count: cols), count: rows)
        var fadeAt = Array(repeating: Array(repeating: false, count: cols), count: rows)

        for col in 0..<cols {
            var row = 0
            while row < rows {
                if obstacles[row][col].isStone {
                    row += 1
                    continue
                }

                let segmentStart = row
                var emptyRows: [Int] = []
                while row < rows && !obstacles[row][col].isStone {
                    if board[row][col] == nil {
                        emptyRows.append(row)
                    }
                    row += 1
                }

                let fallCells = MotionPolicy.spawnFallCells(
                    segmentStartRow: segmentStart,
                    newGemCount: emptyRows.count
                )
                let fadesIn = MotionPolicy.spawnFadesIn(segmentStartRow: segmentStart)
                for emptyRow in emptyRows {
                    fallCellsAt[emptyRow][col] = fallCells
                    fadeAt[emptyRow][col] = fadesIn
                }
            }
        }

        var fallCellsByID: [UUID: Int] = [:]
        var fadeIDs: Set<UUID> = []

        // Keep the previous column/row spawn order so generated kinds stay the same.
        for col in 0..<cols {
            for row in 0..<rows {
                if obstacles[row][col].isStone { continue }
                if board[row][col] == nil {
                    let position = GridPosition(row: row, col: col)
                    let gem = GemTile(kind: nextRefillKind(), position: position)
                    tiles.append(gem)
                    board[row][col] = gem.id
                    obstacles[row][col] = .none
                    let fallCells = fallCellsAt[row][col]
                    if fallCells > 0 {
                        fallCellsByID[gem.id] = fallCells
                        if fadeAt[row][col] {
                            fadeIDs.insert(gem.id)
                        }
                    }
                }
            }
        }

        lastSpawnFallCells = fallCellsByID
        lastSpawnFadeIDs = fadeIDs
        lastSpawnToken += 1
        return fallCellsByID.values.max() ?? 0
    }

    private func clearCascadeSpawnMotion() {
        lastSpawnFallCells = [:]
        lastSpawnFadeIDs = []
        lastSpawnToken = 0
    }

    private func clearCreatedSpecialMotion() {
        lastCreatedSpecialIDs = []
        lastCreatedSpecialToken = 0
    }

    private func clearActivatedSpecialMotion() {
        lastActivatedSpecials = []
        lastActivatedSpecialToken = 0
    }

    private func clearObstacleHitMotion() {
        lastObstacleHits = []
        lastObstacleHitToken = 0
    }

    private func clearCascadeComboMotion() {
        lastCascadeCombo = 0
        lastCascadePoints = 0
        lastCascadeToken = 0
    }

    private func findMatchRuns() -> [MatchRun] {
        var runs: [MatchRun] = []

        for row in 0..<rows {
            var ids: [UUID] = []
            var positions: [GridPosition] = []
            var runKind: GemKind?

            for col in 0..<cols {
                let position = GridPosition(row: row, col: col)
                guard let kind = matchableKind(at: position), let id = board[row][col] else {
                    if ids.count >= 3 {
                        runs.append(MatchRun(ids: ids, positions: positions, kind: runKind!, isHorizontal: true))
                    }
                    ids = []; positions = []; runKind = nil
                    continue
                }
                if kind == runKind {
                    ids.append(id); positions.append(position)
                } else {
                    if ids.count >= 3 {
                        runs.append(MatchRun(ids: ids, positions: positions, kind: runKind!, isHorizontal: true))
                    }
                    ids = [id]; positions = [position]; runKind = kind
                }
            }
            if ids.count >= 3, let runKind {
                runs.append(MatchRun(ids: ids, positions: positions, kind: runKind, isHorizontal: true))
            }
        }

        for col in 0..<cols {
            var ids: [UUID] = []
            var positions: [GridPosition] = []
            var runKind: GemKind?

            for row in 0..<rows {
                let position = GridPosition(row: row, col: col)
                guard let kind = matchableKind(at: position), let id = board[row][col] else {
                    if ids.count >= 3 {
                        runs.append(MatchRun(ids: ids, positions: positions, kind: runKind!, isHorizontal: false))
                    }
                    ids = []; positions = []; runKind = nil
                    continue
                }
                if kind == runKind {
                    ids.append(id); positions.append(position)
                } else {
                    if ids.count >= 3 {
                        runs.append(MatchRun(ids: ids, positions: positions, kind: runKind!, isHorizontal: false))
                    }
                    ids = [id]; positions = [position]; runKind = kind
                }
            }
            if ids.count >= 3, let runKind {
                runs.append(MatchRun(ids: ids, positions: positions, kind: runKind, isHorizontal: false))
            }
        }

        return runs
    }

    private func clearInvalidSwapRejection() {
        rejectedPositions = []
    }

    private func evaluateEndState() {
        clearInvalidSwapRejection()
        if goalSatisfied {
            cancelIdleHintTimer()
            hintPositions = []
            isWon = true
            earnedStars = StarRating.calculate(movesLeft: movesLeft, maxMoves: level.moves)
            lastMessage = L10n.tr("game.msg.level_complete")
            GameFeedback.win()
        } else if movesLeft <= 0 {
            cancelIdleHintTimer()
            hintPositions = []
            isLost = true
            earnedStars = 0
            lastMessage = L10n.tr("game.msg.moves_over")
            GameFeedback.lose()
        }
    }

    private var cascadeReduceMotionEnabled: Bool {
        UIAccessibility.isReduceMotionEnabled
    }

    private func pause(milliseconds: Int) async {
        guard !skipsPresentationDelays else { return }
        try? await Task.sleep(for: .milliseconds(milliseconds))
    }

    #if DEBUG
    /// Local simulator capture only. Not used in Release.
    func debugForceWin() {
        cancelIdleHintTimer()
        hintPositions = []
        isBusy = false
        isLost = false
        isWon = true
        earnedStars = 3
        lastMessage = L10n.tr("game.msg.level_complete")
    }

    /// Local simulator capture only. Not used in Release.
    func debugForceLoss() {
        cancelIdleHintTimer()
        hintPositions = []
        isBusy = false
        isWon = false
        isLost = true
        movesLeft = 0
        earnedStars = 0
        lastMessage = L10n.tr("game.msg.moves_over")
    }
    #endif

    // MARK: - Test support

    func installBoardForTesting(_ kinds: [[GemKind]]) {
        cancelIdleHintTimer()
        hintPositions = []
        clearCascadeSpawnMotion()
        clearCreatedSpecialMotion()
        clearActivatedSpecialMotion()
        clearObstacleHitMotion()
        clearCascadeComboMotion()
        tiles = []
        board = Array(repeating: Array(repeating: nil, count: cols), count: rows)
        obstacles = Array(repeating: Array(repeating: .none, count: cols), count: rows)
        for row in 0..<rows {
            for col in 0..<cols {
                let gem = GemTile(kind: kinds[row][col], position: GridPosition(row: row, col: col))
                tiles.append(gem)
                board[row][col] = gem.id
            }
        }
        awaitsBoardEntrance = false
        boardEntranceKind = .none
        selected = nil
        hintPositions = []
    }

    func matchRunCountForTesting() -> Int {
        findMatchRuns().count
    }

    func hasAvailableMoveForTesting() -> Bool {
        hasAvailableMove()
    }

    func ensurePlayableBoardForTesting() {
        ensurePlayableBoardQuietly()
    }

    func seedShuffleForTesting(_ seed: UInt64) {
        shuffleRNGForTesting = SeededGenerator(seed: seed)
    }

    private func nextRefillKind() -> GemKind {
        if refillKindsForTesting.isEmpty {
            return .random()
        }
        return refillKindsForTesting.removeFirst()
    }

    /// Mutates a match-free board until no legal swap remains, so reshuffle can be tested.
    @discardableResult
    func prepareDeadlockedBoardForTesting() -> Bool {
        for _ in 0..<12_000 {
            if findMatchRuns().isEmpty, !hasAvailableMove() {
                return true
            }
            guard let tile = tiles.randomElement(), let index = index(of: tile.id) else { return false }
            let previous = tiles[index].kind
            tiles[index].kind = GemKind.random()
            if !findMatchRuns().isEmpty {
                tiles[index].kind = previous
            }
        }
        return findMatchRuns().isEmpty && !hasAvailableMove()
    }

    func performSwapForTesting(from: GridPosition, to: GridPosition) async {
        skipsPresentationDelays = true
        await performSwap(from: from, to: to)
    }

    func kindForTesting(at position: GridPosition) -> GemKind? {
        tile(at: position)?.kind
    }

    func tileIDForTesting(at position: GridPosition) -> UUID? {
        tile(at: position)?.id
    }

    func setSpecialForTesting(_ special: GemSpecial, at position: GridPosition) {
        guard let id = board[position.row][position.col], let idx = index(of: id) else { return }
        tiles[idx].special = special
    }

    /// Places an obstacle for tests. Stones also remove the gem that occupied the cell.
    func setObstacleForTesting(_ obstacle: CellObstacle, at position: GridPosition) {
        guard isValid(position) else { return }
        if obstacle.isStone, let id = board[position.row][position.col] {
            tiles.removeAll { $0.id == id }
            board[position.row][position.col] = nil
        }
        obstacles[position.row][position.col] = obstacle
    }

    /// Runs one obstacle-hit pass so tests can read the hit batch without a full cascade.
    @discardableResult
    func applyObstacleHitsForTesting(
        clearIDs: Set<UUID>,
        hitPositions: Set<GridPosition>,
        colorMatchedIDs: Set<UUID>
    ) -> Set<UUID> {
        var remaining = clearIDs
        applyObstacleHits(
            clearIDs: &remaining,
            hitPositions: hitPositions,
            colorMatchedIDs: colorMatchedIDs
        )
        return remaining
    }

    /// Runs one special-expansion pass so tests can read the activation batch without a full cascade.
    @discardableResult
    func expandSpecialClearsForTesting(_ ids: Set<UUID>) -> Set<UUID> {
        expandSpecialClears(ids)
    }

    /// Clears the given cells, then returns gravity and spawn fall distances for that cascade step.
    func cascadeFallDistancesForTesting(
        removing positions: [GridPosition]
    ) -> (gravity: Int, spawn: Int) {
        let ids = Set(positions.compactMap { tile(at: $0)?.id })
        remove(ids: ids)
        return (applyGravity(), spawnNewGems())
    }
}

/// One stripe or bomb that fired while expanding a clear. Presentation uses position, shape, and color.
struct SpecialActivationEvent: Identifiable, Equatable {
    let id: UUID
    let position: GridPosition
    let special: GemSpecial
    let kind: GemKind

    init(
        id: UUID = UUID(),
        position: GridPosition,
        special: GemSpecial,
        kind: GemKind
    ) {
        self.id = id
        self.position = position
        self.special = special
        self.kind = kind
    }
}

/// One ice, chain, or stone cell that reacted to a clear. Presentation uses position, kind, and outcome.
struct ObstacleHitEvent: Identifiable, Equatable {
    let id: UUID
    let position: GridPosition
    let kind: ObstacleHitKind
    let outcome: ObstacleHitOutcome

    init(
        id: UUID = UUID(),
        position: GridPosition,
        kind: ObstacleHitKind,
        outcome: ObstacleHitOutcome
    ) {
        self.id = id
        self.position = position
        self.kind = kind
        self.outcome = outcome
    }
}

enum ObstacleHitKind: Equatable {
    case ice
    case chain
    case stone
}

enum ObstacleHitOutcome: Equatable {
    case damaged
    case broken
    case resisted
    case destroyed
}
