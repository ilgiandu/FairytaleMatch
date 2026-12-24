import XCTest
@testable import GemMatch

@MainActor
final class Match3GameTests: XCTestCase {
    func testDetectsHorizontalMatchAfterSwapSetup() {
        let game = Match3Game(level: LevelCatalog.level(id: 1)!)
        game.installBoardForTesting(matchSwapBoard())

        XCTAssertEqual(game.matchRunCountForTesting(), 0)
        XCTAssertEqual(game.kindForTesting(at: GridPosition(row: 0, col: 0)), .ruby)
        XCTAssertEqual(game.kindForTesting(at: GridPosition(row: 0, col: 1)), .ruby)
        XCTAssertEqual(game.kindForTesting(at: GridPosition(row: 0, col: 2)), .sapphire)
        XCTAssertEqual(game.kindForTesting(at: GridPosition(row: 1, col: 2)), .ruby)
    }

    func testSwapCreatesMatchAndCascadeClearsGems() async {
        let game = Match3Game(level: LevelCatalog.level(id: 1)!)
        game.installBoardForTesting(matchSwapBoard())
        let startMoves = game.movesLeft
        let startScore = game.score

        await game.performSwapForTesting(
            from: GridPosition(row: 0, col: 2),
            to: GridPosition(row: 1, col: 2)
        )

        XCTAssertEqual(game.movesLeft, startMoves - 1)
        XCTAssertGreaterThan(game.score, startScore)
        XCTAssertEqual(game.tiles.count, 64)
        XCTAssertEqual(game.matchRunCountForTesting(), 0)
        XCTAssertFalse(game.isBusy)
    }

    func testInvalidSwapDoesNotSpendMoveAndClearsRejection() async {
        let game = Match3Game(level: LevelCatalog.level(id: 1)!)
        game.installBoardForTesting(fillerBoard())
        let from = GridPosition(row: 0, col: 0)
        let to = GridPosition(row: 0, col: 1)
        let startMoves = game.movesLeft
        let fromKind = game.kindForTesting(at: from)
        let toKind = game.kindForTesting(at: to)

        await game.performSwapForTesting(from: from, to: to)

        XCTAssertEqual(game.movesLeft, startMoves)
        XCTAssertEqual(game.kindForTesting(at: from), fromKind)
        XCTAssertEqual(game.kindForTesting(at: to), toKind)
        XCTAssertEqual(game.rejectionToken, 1)
        XCTAssertTrue(game.rejectedPositions.isEmpty)
        XCTAssertNil(game.lastMessage)
        XCTAssertNil(game.selected)
        XCTAssertFalse(game.isBusy)

        await game.performSwapForTesting(from: from, to: to)

        XCTAssertEqual(game.movesLeft, startMoves)
        XCTAssertEqual(game.rejectionToken, 2)
        XCTAssertTrue(game.rejectedPositions.isEmpty)
        XCTAssertFalse(game.isBusy)
    }

    func testCanSwapFromDirectionRejectsEdgesChainsAndStones() {
        let openGame = Match3Game(level: LevelCatalog.level(id: 1)!)
        openGame.installBoardForTesting(fillerBoard())
        XCTAssertFalse(openGame.canSwap(from: GridPosition(row: 0, col: 0), direction: .up))
        XCTAssertFalse(openGame.canSwap(from: GridPosition(row: 0, col: 0), direction: .left))
        XCTAssertTrue(openGame.canSwap(from: GridPosition(row: 0, col: 0), direction: .right))
        XCTAssertTrue(openGame.canSwap(from: GridPosition(row: 0, col: 0), direction: .down))

        let iceGame = Match3Game(level: LevelCatalog.level(id: 11)!)
        XCTAssertTrue(iceGame.canSwap(from: GridPosition(row: 0, col: 0), direction: .right))

        let chainGame = Match3Game(level: LevelCatalog.level(id: 31)!)
        XCTAssertFalse(chainGame.canSwap(from: GridPosition(row: 3, col: 3), direction: .right))
        XCTAssertFalse(chainGame.canSwap(from: GridPosition(row: 3, col: 2), direction: .right))
        XCTAssertTrue(chainGame.canSwap(from: GridPosition(row: 3, col: 1), direction: .right))

        let stoneGame = Match3Game(level: LevelCatalog.level(id: 22)!)
        XCTAssertFalse(stoneGame.canSwap(from: GridPosition(row: 3, col: 1), direction: .right))
        XCTAssertFalse(stoneGame.canSwap(from: GridPosition(row: 3, col: 2), direction: .left))
        XCTAssertTrue(stoneGame.canSwap(from: GridPosition(row: 3, col: 0), direction: .right))
    }

    func testDeadlockBoardIsReshuffledIntoPlayableState() {
        let game = Match3Game(level: LevelCatalog.level(id: 1)!)
        game.installBoardForTesting(fillerBoard())
        XCTAssertEqual(game.matchRunCountForTesting(), 0)

        XCTAssertTrue(game.prepareDeadlockedBoardForTesting())
        XCTAssertFalse(game.hasAvailableMoveForTesting())
        XCTAssertEqual(game.matchRunCountForTesting(), 0)

        game.ensurePlayableBoardForTesting()

        XCTAssertTrue(game.hasAvailableMoveForTesting())
        XCTAssertEqual(game.tiles.count, 64)
        XCTAssertEqual(game.matchRunCountForTesting(), 0)
    }

    func testFreshBoardAlwaysHasAMove() {
        let game = Match3Game(level: LevelCatalog.level(id: 1)!)
        XCTAssertTrue(game.hasAvailableMoveForTesting())
        XCTAssertEqual(game.tiles.count, 64)
        XCTAssertEqual(game.matchRunCountForTesting(), 0)
    }

    func testLevelLoadDoesNotMarkGemsAsFalling() {
        let game = Match3Game(level: LevelCatalog.level(id: 1)!)
        XCTAssertTrue(game.lastSpawnFallCells.isEmpty)
        XCTAssertTrue(game.lastSpawnFadeIDs.isEmpty)
        XCTAssertEqual(game.lastSpawnToken, 0)

        game.installBoardForTesting(fillerBoard())
        XCTAssertTrue(game.lastSpawnFallCells.isEmpty)
        XCTAssertEqual(game.lastSpawnToken, 0)

        game.startLevel(LevelCatalog.level(id: 2)!)
        XCTAssertTrue(game.lastSpawnFallCells.isEmpty)
        XCTAssertTrue(game.lastSpawnFadeIDs.isEmpty)
        XCTAssertEqual(game.lastSpawnToken, 0)
        XCTAssertEqual(game.tiles.count, 64)
    }

    func testCascadeRefillRecordsCompactFallDistances() async {
        let game = Match3Game(level: LevelCatalog.level(id: 1)!)
        game.installBoardForTesting(matchSwapBoard())

        await game.performSwapForTesting(
            from: GridPosition(row: 0, col: 2),
            to: GridPosition(row: 1, col: 2)
        )

        XCTAssertFalse(game.lastSpawnFallCells.isEmpty)
        XCTAssertTrue(game.lastSpawnFadeIDs.isEmpty)
        XCTAssertGreaterThan(game.lastSpawnToken, 0)

        for col in 0..<game.cols {
            let spawned = game.tiles
                .filter { $0.position.col == col && game.lastSpawnFallCells[$0.id] != nil }
                .sorted { $0.position.row < $1.position.row }
            guard !spawned.isEmpty else { continue }

            XCTAssertEqual(spawned.map(\.position.row), Array(0..<spawned.count))
            for tile in spawned {
                XCTAssertEqual(game.lastSpawnFallCells[tile.id], spawned.count)
            }
        }

        game.restart()
        XCTAssertTrue(game.lastSpawnFallCells.isEmpty)
        XCTAssertTrue(game.lastSpawnFadeIDs.isEmpty)
        XCTAssertEqual(game.lastSpawnToken, 0)
    }

    func testLevelLoadDoesNotMarkCreatedSpecials() {
        let game = Match3Game(level: LevelCatalog.level(id: 1)!)
        XCTAssertTrue(game.lastCreatedSpecialIDs.isEmpty)
        XCTAssertEqual(game.lastCreatedSpecialToken, 0)

        game.installBoardForTesting(fillerBoard())
        XCTAssertTrue(game.lastCreatedSpecialIDs.isEmpty)
        XCTAssertEqual(game.lastCreatedSpecialToken, 0)

        game.startLevel(LevelCatalog.level(id: 2)!)
        XCTAssertTrue(game.lastCreatedSpecialIDs.isEmpty)
        XCTAssertEqual(game.lastCreatedSpecialToken, 0)
        XCTAssertEqual(game.tiles.count, 64)
    }

    func testMatchOfFourMarksTheCreatedSpecial() async {
        let game = Match3Game(level: LevelCatalog.level(id: 1)!)
        game.installBoardForTesting(matchFourSwapBoard())
        XCTAssertEqual(game.matchRunCountForTesting(), 0)
        XCTAssertTrue(game.lastCreatedSpecialIDs.isEmpty)
        XCTAssertEqual(game.lastCreatedSpecialToken, 0)

        await game.performSwapForTesting(
            from: GridPosition(row: 0, col: 2),
            to: GridPosition(row: 1, col: 2)
        )

        XCTAssertFalse(game.lastCreatedSpecialIDs.isEmpty)
        XCTAssertGreaterThan(game.lastCreatedSpecialToken, 0)
        XCTAssertTrue(game.clearingIDs.isEmpty)

        for id in game.lastCreatedSpecialIDs {
            let tile = game.tiles.first { $0.id == id }
            XCTAssertNotNil(tile)
            XCTAssertNotEqual(tile?.special, GemSpecial.none)
            XCTAssertFalse(game.clearingIDs.contains(id))
        }

        game.restart()
        XCTAssertTrue(game.lastCreatedSpecialIDs.isEmpty)
        XCTAssertEqual(game.lastCreatedSpecialToken, 0)
    }

    func testKnownCascadeReportsMeasuredGravityAndSpawnFalls() {
        let bottomGame = Match3Game(level: LevelCatalog.level(id: 1)!)
        bottomGame.installBoardForTesting(fillerBoard())
        let bottomClear = bottomGame.cascadeFallDistancesForTesting(
            removing: [
                GridPosition(row: 5, col: 0),
                GridPosition(row: 6, col: 0),
                GridPosition(row: 7, col: 0)
            ]
        )
        XCTAssertEqual(bottomClear.gravity, 3)
        XCTAssertEqual(bottomClear.spawn, 3)
        XCTAssertEqual(max(bottomClear.gravity, bottomClear.spawn), 3)

        let topGame = Match3Game(level: LevelCatalog.level(id: 1)!)
        topGame.installBoardForTesting(fillerBoard())
        let topClear = topGame.cascadeFallDistancesForTesting(
            removing: [
                GridPosition(row: 0, col: 1),
                GridPosition(row: 1, col: 1),
                GridPosition(row: 2, col: 1)
            ]
        )
        XCTAssertEqual(topClear.gravity, 0)
        XCTAssertEqual(topClear.spawn, 3)
        XCTAssertEqual(max(topClear.gravity, topClear.spawn), 3)

        let singleGame = Match3Game(level: LevelCatalog.level(id: 1)!)
        singleGame.installBoardForTesting(fillerBoard())
        let singleClear = singleGame.cascadeFallDistancesForTesting(
            removing: [GridPosition(row: 7, col: 2)]
        )
        XCTAssertEqual(singleClear.gravity, 1)
        XCTAssertEqual(singleClear.spawn, 1)
        XCTAssertEqual(max(singleClear.gravity, singleClear.spawn), 1)
    }

    private func matchFourSwapBoard() -> [[GemKind]] {
        var kinds = fillerBoard()
        kinds[0][0] = .ruby
        kinds[0][1] = .ruby
        kinds[0][2] = .sapphire
        kinds[0][3] = .ruby
        kinds[0][4] = .emerald
        kinds[1][0] = .topaz
        kinds[1][1] = .amethyst
        kinds[1][2] = .ruby
        kinds[1][3] = .topaz
        kinds[2][2] = .emerald
        return kinds
    }

    private func matchSwapBoard() -> [[GemKind]] {
        var kinds = fillerBoard()
        kinds[0][0] = .ruby
        kinds[0][1] = .ruby
        kinds[0][2] = .sapphire
        kinds[1][2] = .ruby
        kinds[0][3] = .emerald
        kinds[1][0] = .topaz
        kinds[1][1] = .amethyst
        return kinds
    }

    private func fillerBoard() -> [[GemKind]] {
        let palette = GemKind.allCases
        return (0..<8).map { row in
            (0..<8).map { col in
                palette[(row + 2 * col) % palette.count]
            }
        }
    }
}
