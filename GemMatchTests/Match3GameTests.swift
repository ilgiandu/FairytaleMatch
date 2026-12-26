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

        game.seedShuffleForTesting(1)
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

    func testLevelLoadDoesNotMarkActivatedSpecials() {
        let game = Match3Game(level: LevelCatalog.level(id: 1)!)
        XCTAssertTrue(game.lastActivatedSpecials.isEmpty)
        XCTAssertEqual(game.lastActivatedSpecialToken, 0)

        game.installBoardForTesting(fillerBoard())
        XCTAssertTrue(game.lastActivatedSpecials.isEmpty)
        XCTAssertEqual(game.lastActivatedSpecialToken, 0)

        game.startLevel(LevelCatalog.level(id: 2)!)
        XCTAssertTrue(game.lastActivatedSpecials.isEmpty)
        XCTAssertEqual(game.lastActivatedSpecialToken, 0)
        XCTAssertEqual(game.tiles.count, 64)
    }

    func testNormalMatchDoesNotRecordSpecialActivations() async {
        let game = Match3Game(level: LevelCatalog.level(id: 1)!)
        game.installBoardForTesting(matchSwapBoard())
        XCTAssertTrue(game.lastActivatedSpecials.isEmpty)
        XCTAssertEqual(game.lastActivatedSpecialToken, 0)

        let plainIDs = Set(
            [
                GridPosition(row: 0, col: 0),
                GridPosition(row: 0, col: 1),
                GridPosition(row: 1, col: 2)
            ].compactMap { game.tileIDForTesting(at: $0) }
        )
        _ = game.expandSpecialClearsForTesting(plainIDs)
        XCTAssertTrue(game.lastActivatedSpecials.isEmpty)
        XCTAssertEqual(game.lastActivatedSpecialToken, 0)

        await game.performSwapForTesting(
            from: GridPosition(row: 0, col: 2),
            to: GridPosition(row: 1, col: 2)
        )

        XCTAssertGreaterThan(game.score, 0)
        XCTAssertTrue(game.lastActivatedSpecials.isEmpty)
        XCTAssertEqual(game.lastActivatedSpecialToken, 0)
    }

    func testStripeActivationRecordsTheFiredSpecial() {
        let game = Match3Game(level: LevelCatalog.level(id: 1)!)
        game.installBoardForTesting(fillerBoard())
        let position = GridPosition(row: 2, col: 3)
        game.setSpecialForTesting(.stripeRow, at: position)
        let id = game.tileIDForTesting(at: position)!
        let kind = game.kindForTesting(at: position)!

        _ = game.expandSpecialClearsForTesting([id])

        XCTAssertEqual(game.lastActivatedSpecialToken, 1)
        XCTAssertEqual(game.lastActivatedSpecials.count, 1)
        XCTAssertEqual(game.lastActivatedSpecials[0].position, position)
        XCTAssertEqual(game.lastActivatedSpecials[0].special, .stripeRow)
        XCTAssertEqual(game.lastActivatedSpecials[0].kind, kind)

        game.restart()
        XCTAssertTrue(game.lastActivatedSpecials.isEmpty)
        XCTAssertEqual(game.lastActivatedSpecialToken, 0)
    }

    func testStripeBombChainRecordsTwoActivations() {
        let game = Match3Game(level: LevelCatalog.level(id: 1)!)
        game.installBoardForTesting(fillerBoard())
        let stripePosition = GridPosition(row: 4, col: 1)
        let bombPosition = GridPosition(row: 4, col: 6)
        game.setSpecialForTesting(.stripeRow, at: stripePosition)
        game.setSpecialForTesting(.bomb, at: bombPosition)
        let stripeID = game.tileIDForTesting(at: stripePosition)!

        _ = game.expandSpecialClearsForTesting([stripeID])

        XCTAssertEqual(game.lastActivatedSpecialToken, 1)
        XCTAssertEqual(game.lastActivatedSpecials.count, 2)
        XCTAssertEqual(
            Set(game.lastActivatedSpecials.map(\.special)),
            Set([.stripeRow, .bomb])
        )
        XCTAssertTrue(game.lastActivatedSpecials.contains { $0.position == stripePosition && $0.special == .stripeRow })
        XCTAssertTrue(game.lastActivatedSpecials.contains { $0.position == bombPosition && $0.special == .bomb })
        XCTAssertEqual(
            game.lastActivatedSpecials.first { $0.special == .stripeRow }?.kind,
            game.kindForTesting(at: stripePosition)
        )
        XCTAssertEqual(
            game.lastActivatedSpecials.first { $0.special == .bomb }?.kind,
            game.kindForTesting(at: bombPosition)
        )
    }

    func testBombPackRecordsFiveActivations() {
        let game = Match3Game(level: LevelCatalog.level(id: 1)!)
        game.installBoardForTesting(fillerBoard())
        let positions = [
            GridPosition(row: 0, col: 0),
            GridPosition(row: 0, col: 7),
            GridPosition(row: 3, col: 3),
            GridPosition(row: 7, col: 0),
            GridPosition(row: 7, col: 7)
        ]
        var ids: Set<UUID> = []
        for position in positions {
            game.setSpecialForTesting(.bomb, at: position)
            ids.insert(game.tileIDForTesting(at: position)!)
        }

        _ = game.expandSpecialClearsForTesting(ids)

        XCTAssertEqual(game.lastActivatedSpecialToken, 1)
        XCTAssertEqual(game.lastActivatedSpecials.count, 5)
        XCTAssertTrue(game.lastActivatedSpecials.allSatisfy { $0.special == .bomb })
        XCTAssertEqual(Set(game.lastActivatedSpecials.map(\.position)), Set(positions))
    }

    func testActivatingAStripeBySwapRaisesTheActivationToken() async {
        let game = Match3Game(level: LevelCatalog.level(id: 1)!)
        game.installBoardForTesting(fillerBoard())
        let from = GridPosition(row: 3, col: 3)
        let to = GridPosition(row: 3, col: 4)
        game.setSpecialForTesting(.stripeCol, at: from)

        await game.performSwapForTesting(from: from, to: to)

        XCTAssertGreaterThan(game.lastActivatedSpecialToken, 0)
        XCTAssertFalse(game.lastActivatedSpecials.isEmpty)
        XCTAssertEqual(game.tiles.count, 64)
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

    func testLevelLoadDoesNotMarkObstacleHits() {
        let game = Match3Game(level: LevelCatalog.level(id: 1)!)
        XCTAssertTrue(game.lastObstacleHits.isEmpty)
        XCTAssertEqual(game.lastObstacleHitToken, 0)

        game.installBoardForTesting(fillerBoard())
        XCTAssertTrue(game.lastObstacleHits.isEmpty)
        XCTAssertEqual(game.lastObstacleHitToken, 0)

        game.startLevel(LevelCatalog.level(id: 2)!)
        XCTAssertTrue(game.lastObstacleHits.isEmpty)
        XCTAssertEqual(game.lastObstacleHitToken, 0)
        XCTAssertEqual(game.tiles.count, 64)
    }

    func testIceHitRecordsDamageThenBreakAndKeepsTheGem() {
        let game = Match3Game(level: LevelCatalog.level(id: 1)!)
        game.installBoardForTesting(fillerBoard())
        let position = GridPosition(row: 2, col: 3)
        game.setObstacleForTesting(.ice(remaining: 2), at: position)
        let id = game.tileIDForTesting(at: position)!

        let firstClear = game.applyObstacleHitsForTesting(
            clearIDs: [id],
            hitPositions: [position],
            colorMatchedIDs: [id]
        )

        XCTAssertTrue(firstClear.isEmpty)
        XCTAssertEqual(game.obstacle(at: position), .ice(remaining: 1))
        XCTAssertEqual(game.tileIDForTesting(at: position), id)
        XCTAssertEqual(game.lastObstacleHitToken, 1)
        XCTAssertEqual(game.lastObstacleHits.count, 1)
        XCTAssertEqual(game.lastObstacleHits[0].position, position)
        XCTAssertEqual(game.lastObstacleHits[0].kind, .ice)
        XCTAssertEqual(game.lastObstacleHits[0].outcome, .damaged)

        let secondClear = game.applyObstacleHitsForTesting(
            clearIDs: [id],
            hitPositions: [position],
            colorMatchedIDs: [id]
        )

        XCTAssertTrue(secondClear.isEmpty)
        XCTAssertEqual(game.obstacle(at: position), .none)
        XCTAssertEqual(game.tileIDForTesting(at: position), id)
        XCTAssertEqual(game.lastObstacleHitToken, 2)
        XCTAssertEqual(game.lastObstacleHits[0].kind, .ice)
        XCTAssertEqual(game.lastObstacleHits[0].outcome, .broken)

        game.restart()
        XCTAssertTrue(game.lastObstacleHits.isEmpty)
        XCTAssertEqual(game.lastObstacleHitToken, 0)
    }

    func testColorMatchBreaksAChainAndKeepsTheGem() {
        let game = Match3Game(level: LevelCatalog.level(id: 1)!)
        game.installBoardForTesting(fillerBoard())
        let position = GridPosition(row: 4, col: 1)
        game.setObstacleForTesting(.chain, at: position)
        let id = game.tileIDForTesting(at: position)!

        let remaining = game.applyObstacleHitsForTesting(
            clearIDs: [id],
            hitPositions: [position],
            colorMatchedIDs: [id]
        )

        XCTAssertTrue(remaining.isEmpty)
        XCTAssertEqual(game.obstacle(at: position), .none)
        XCTAssertEqual(game.tileIDForTesting(at: position), id)
        XCTAssertEqual(game.lastObstacleHitToken, 1)
        XCTAssertEqual(game.lastObstacleHits.count, 1)
        XCTAssertEqual(game.lastObstacleHits[0].position, position)
        XCTAssertEqual(game.lastObstacleHits[0].kind, .chain)
        XCTAssertEqual(game.lastObstacleHits[0].outcome, .broken)
    }

    func testSpecialClearLeavesAChainStandingAndKeepsTheGem() {
        let game = Match3Game(level: LevelCatalog.level(id: 1)!)
        game.installBoardForTesting(fillerBoard())
        let position = GridPosition(row: 5, col: 5)
        game.setObstacleForTesting(.chain, at: position)
        let id = game.tileIDForTesting(at: position)!

        let remaining = game.applyObstacleHitsForTesting(
            clearIDs: [id],
            hitPositions: [position],
            colorMatchedIDs: []
        )

        XCTAssertTrue(remaining.isEmpty)
        XCTAssertEqual(game.obstacle(at: position), .chain)
        XCTAssertEqual(game.tileIDForTesting(at: position), id)
        XCTAssertEqual(game.lastObstacleHitToken, 1)
        XCTAssertEqual(game.lastObstacleHits.count, 1)
        XCTAssertEqual(game.lastObstacleHits[0].position, position)
        XCTAssertEqual(game.lastObstacleHits[0].kind, .chain)
        XCTAssertEqual(game.lastObstacleHits[0].outcome, .resisted)
    }

    func testAdjacentMatchDamagesThenDestroysAStone() {
        let game = Match3Game(level: LevelCatalog.level(id: 1)!)
        game.installBoardForTesting(fillerBoard())
        let stone = GridPosition(row: 3, col: 3)
        let neighbor = GridPosition(row: 3, col: 2)
        game.setObstacleForTesting(.stone(remaining: 2), at: stone)
        XCTAssertNil(game.tileIDForTesting(at: stone))

        _ = game.applyObstacleHitsForTesting(
            clearIDs: [],
            hitPositions: [neighbor],
            colorMatchedIDs: []
        )

        XCTAssertEqual(game.obstacle(at: stone), .stone(remaining: 1))
        XCTAssertEqual(game.lastObstacleHitToken, 1)
        XCTAssertEqual(game.lastObstacleHits.count, 1)
        XCTAssertEqual(game.lastObstacleHits[0].position, stone)
        XCTAssertEqual(game.lastObstacleHits[0].kind, .stone)
        XCTAssertEqual(game.lastObstacleHits[0].outcome, .damaged)

        _ = game.applyObstacleHitsForTesting(
            clearIDs: [],
            hitPositions: [neighbor],
            colorMatchedIDs: []
        )

        XCTAssertEqual(game.obstacle(at: stone), .none)
        XCTAssertEqual(game.lastObstacleHitToken, 2)
        XCTAssertEqual(game.lastObstacleHits[0].kind, .stone)
        XCTAssertEqual(game.lastObstacleHits[0].outcome, .destroyed)
    }

    func testCascadeWithoutObstaclesRecordsNoHitEvents() async {
        let game = Match3Game(level: LevelCatalog.level(id: 1)!)
        game.installBoardForTesting(matchSwapBoard())
        XCTAssertTrue(game.lastObstacleHits.isEmpty)
        XCTAssertEqual(game.lastObstacleHitToken, 0)

        await game.performSwapForTesting(
            from: GridPosition(row: 0, col: 2),
            to: GridPosition(row: 1, col: 2)
        )

        XCTAssertGreaterThan(game.score, 0)
        XCTAssertTrue(game.lastObstacleHits.isEmpty)
        XCTAssertEqual(game.lastObstacleHitToken, 0)
    }

    func testMatchAgainstIceRaisesTheObstacleHitToken() async {
        let game = Match3Game(level: LevelCatalog.level(id: 1)!)
        game.installBoardForTesting(matchSwapBoard())
        let iced = GridPosition(row: 0, col: 0)
        game.setObstacleForTesting(.ice(remaining: 2), at: iced)
        let icedID = game.tileIDForTesting(at: iced)!
        // First refill fills (0,1) then (0,2). These kinds leave the iced ruby
        // unmatched, so the cascade stops after a single damaged hit.
        game.refillKindsForTesting = [.sapphire, .topaz]

        await game.performSwapForTesting(
            from: GridPosition(row: 0, col: 2),
            to: GridPosition(row: 1, col: 2)
        )

        let surviving = game.tiles.first { $0.id == icedID }
        XCTAssertNotNil(surviving)
        if let surviving {
            XCTAssertEqual(game.obstacle(at: surviving.position), .ice(remaining: 1))
        }
        XCTAssertGreaterThan(game.lastObstacleHitToken, 0)
        XCTAssertTrue(game.lastObstacleHits.contains { $0.position == iced && $0.kind == .ice && $0.outcome == .damaged })
    }

    func testLevelLoadDoesNotMarkCascadeCombo() {
        let game = Match3Game(level: LevelCatalog.level(id: 1)!)
        XCTAssertEqual(game.lastCascadeCombo, 0)
        XCTAssertEqual(game.lastCascadePoints, 0)
        XCTAssertEqual(game.lastCascadeToken, 0)

        game.installBoardForTesting(fillerBoard())
        XCTAssertEqual(game.lastCascadeCombo, 0)
        XCTAssertEqual(game.lastCascadePoints, 0)
        XCTAssertEqual(game.lastCascadeToken, 0)

        game.startLevel(LevelCatalog.level(id: 2)!)
        XCTAssertEqual(game.lastCascadeCombo, 0)
        XCTAssertEqual(game.lastCascadePoints, 0)
        XCTAssertEqual(game.lastCascadeToken, 0)
        XCTAssertEqual(game.tiles.count, 64)
    }

    func testResolvedMatchExposesCascadeComboAndPoints() async {
        let game = Match3Game(level: LevelCatalog.level(id: 1)!)
        game.installBoardForTesting(matchSwapBoard())
        XCTAssertEqual(game.lastCascadeToken, 0)
        let startScore = game.score

        await game.performSwapForTesting(
            from: GridPosition(row: 0, col: 2),
            to: GridPosition(row: 1, col: 2)
        )

        XCTAssertGreaterThan(game.lastCascadeToken, 0)
        XCTAssertGreaterThanOrEqual(game.lastCascadeCombo, 1)
        XCTAssertGreaterThan(game.lastCascadePoints, 0)
        XCTAssertEqual(game.lastCascadePoints % (50 * game.lastCascadeCombo), 0)
        XCTAssertGreaterThanOrEqual(game.score - startScore, game.lastCascadePoints)
        if game.lastCascadeToken == 1 {
            XCTAssertEqual(game.lastCascadeCombo, 1)
            XCTAssertEqual(game.score - startScore, game.lastCascadePoints)
        }

        game.restart()
        XCTAssertEqual(game.lastCascadeCombo, 0)
        XCTAssertEqual(game.lastCascadePoints, 0)
        XCTAssertEqual(game.lastCascadeToken, 0)
    }

    func testStartLevelAndRestartAdvanceTheEntranceToken() {
        let game = Match3Game(level: LevelCatalog.level(id: 1)!)
        XCTAssertEqual(game.boardEntranceToken, 1)
        XCTAssertEqual(game.boardEntranceKind, .full)
        XCTAssertTrue(game.awaitsBoardEntrance)
        XCTAssertNil(game.selected)
        XCTAssertTrue(game.hintPositions.isEmpty)

        game.completeBoardEntrance()
        XCTAssertFalse(game.awaitsBoardEntrance)

        game.installBoardForTesting(fillerBoard())
        XCTAssertEqual(game.boardEntranceKind, .none)
        XCTAssertFalse(game.awaitsBoardEntrance)
        XCTAssertEqual(game.boardEntranceToken, 1)

        game.startLevel(LevelCatalog.level(id: 2)!)
        XCTAssertEqual(game.boardEntranceToken, 2)
        XCTAssertEqual(game.boardEntranceKind, .full)
        XCTAssertTrue(game.awaitsBoardEntrance)

        game.restart()
        XCTAssertEqual(game.boardEntranceToken, 3)
        XCTAssertEqual(game.boardEntranceKind, .abbreviated)
        XCTAssertTrue(game.awaitsBoardEntrance)
        XCTAssertEqual(game.tiles.count, 64)
    }

    func testTapDuringEntranceDoesNotSelectOrSpendMoves() {
        let game = Match3Game(level: LevelCatalog.level(id: 1)!)
        let startMoves = game.movesLeft
        let position = GridPosition(row: 0, col: 0)

        game.tap(at: position)
        XCTAssertNil(game.selected)
        XCTAssertEqual(game.movesLeft, startMoves)

        game.completeBoardEntrance()
        game.tap(at: position)
        XCTAssertEqual(game.selected, position)
        XCTAssertEqual(game.movesLeft, startMoves)
    }

    func testRemainingObjectiveUsesExistingScoreAndCollectValues() {
        let scoreGame = Match3Game(level: LevelCatalog.level(id: 1)!)
        XCTAssertEqual(scoreGame.remainingObjectiveCount, 1_200)
        XCTAssertEqual(scoreGame.remainingObjectiveText, L10n.trf("game.remaining_points", 1_200))

        let collectGame = Match3Game(level: LevelCatalog.level(id: 2)!)
        XCTAssertEqual(collectGame.remainingObjectiveCount, 18)
        XCTAssertEqual(
            collectGame.remainingObjectiveText,
            L10n.trf("game.remaining_gems", 18, GemKind.ruby.displayName.lowercased())
        )

        scoreGame.debugForceLoss()
        XCTAssertEqual(scoreGame.remainingObjectiveCount, 1_200)
        XCTAssertTrue(scoreGame.isLost)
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
