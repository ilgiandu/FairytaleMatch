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
