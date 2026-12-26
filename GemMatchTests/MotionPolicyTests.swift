import XCTest
@testable import GemMatch

final class MotionPolicyTests: XCTestCase {
    func testNormalMotionKeepsCurrentBoardTokens() {
        XCTAssertEqual(MotionPolicy.selectionScale, 1.06)
        XCTAssertEqual(MotionPolicy.hintScale, 1.02)
        XCTAssertEqual(MotionPolicy.hintPulseMinOpacity, 0.82)
        XCTAssertEqual(MotionPolicy.hintPulseDuration, 0.85)
        XCTAssertEqual(MotionPolicy.boardPunchScale, 0.978)
        XCTAssertEqual(MotionPolicy.boardPunchHold, 0.09)
        XCTAssertEqual(
            MotionPolicy.gemRestScale(theme: .gems, isSelected: true, isHinted: false),
            1.06
        )
        XCTAssertEqual(
            MotionPolicy.gemRestScale(theme: .marineRelics, isSelected: false, isHinted: true),
            1.02
        )
    }

    func testReduceMotionKeepsHintVisibleWithoutPulseOrPunch() {
        XCTAssertFalse(MotionPolicy.allowsHintPulse(reduceMotion: true))
        XCTAssertNil(MotionPolicy.hintPulseAnimation(reduceMotion: true))
        XCTAssertEqual(
            MotionPolicy.hintOpacity(isActive: true, pulsed: false, reduceMotion: true),
            1
        )
        XCTAssertFalse(MotionPolicy.allowsBoardPunch(reduceMotion: true))
        XCTAssertEqual(MotionPolicy.boardScale(punching: true, reduceMotion: true), 1)
        XCTAssertNil(MotionPolicy.boardPunchAnimation(reduceMotion: true))
    }

    func testNormalMotionStillPulsesHintAndPunchesBoard() {
        XCTAssertTrue(MotionPolicy.allowsHintPulse(reduceMotion: false))
        XCTAssertNotNil(MotionPolicy.hintPulseAnimation(reduceMotion: false))
        XCTAssertEqual(
            MotionPolicy.hintOpacity(isActive: true, pulsed: false, reduceMotion: false),
            0.82
        )
        XCTAssertTrue(MotionPolicy.allowsBoardPunch(reduceMotion: false))
        XCTAssertEqual(MotionPolicy.boardScale(punching: true, reduceMotion: false), 0.978)
        XCTAssertEqual(MotionPolicy.boardScale(punching: true, combo: 1, reduceMotion: false), 0.978)
        XCTAssertNotNil(MotionPolicy.boardPunchAnimation(reduceMotion: false))
    }

    func testButtonPressTokensStayCentralized() {
        XCTAssertEqual(MotionPolicy.buttonPressedScale, 0.96)
        XCTAssertEqual(MotionPolicy.buttonPressedBrightness, -0.04)
        XCTAssertEqual(MotionPolicy.buttonPressSpringResponse, 0.22)
        XCTAssertEqual(MotionPolicy.buttonPressSpringDamping, 0.7)
        XCTAssertEqual(MotionPolicy.buttonPressReducedDuration, 0.12)
    }

    func testButtonPressScalesAndDimsWhenMotionIsAllowed() {
        XCTAssertTrue(MotionPolicy.allowsButtonPressScale(reduceMotion: false))
        XCTAssertEqual(
            MotionPolicy.buttonPressScale(isPressed: true, reduceMotion: false),
            0.96
        )
        XCTAssertEqual(MotionPolicy.buttonPressBrightness(isPressed: true), -0.04)
        XCTAssertEqual(
            MotionPolicy.buttonPressScale(isPressed: false, reduceMotion: false),
            1
        )
        XCTAssertEqual(MotionPolicy.buttonPressBrightness(isPressed: false), 0)
        XCTAssertNil(MotionPolicy.buttonPressAnimation(isPressed: true, reduceMotion: false))
        XCTAssertNotNil(MotionPolicy.buttonPressAnimation(isPressed: false, reduceMotion: false))
    }

    func testReduceMotionKeepsButtonPressDimWithoutScaleOrBounce() {
        XCTAssertFalse(MotionPolicy.allowsButtonPressScale(reduceMotion: true))
        XCTAssertEqual(
            MotionPolicy.buttonPressScale(isPressed: true, reduceMotion: true),
            1
        )
        XCTAssertEqual(
            MotionPolicy.buttonPressScale(isPressed: false, reduceMotion: true),
            1
        )
        XCTAssertEqual(MotionPolicy.buttonPressBrightness(isPressed: true), -0.04)
        XCTAssertNotNil(MotionPolicy.buttonPressAnimation(isPressed: true, reduceMotion: true))
        XCTAssertNotNil(MotionPolicy.buttonPressAnimation(isPressed: false, reduceMotion: true))
    }

    func testInvalidSwapRejectTokensStayCentralized() {
        XCTAssertEqual(MotionPolicy.invalidSwapShakeAmplitude, 3)
        XCTAssertEqual(MotionPolicy.invalidSwapShakeOscillations, 3)
        XCTAssertEqual(MotionPolicy.invalidSwapShakeDuration, 0.30)
        XCTAssertEqual(MotionPolicy.invalidSwapRejectDuration, 0.62)
        XCTAssertEqual(MotionPolicy.invalidSwapRejectMilliseconds, 620)
    }

    func testInvalidSwapShakeMovesOnlyWhenMotionIsAllowed() {
        XCTAssertTrue(MotionPolicy.allowsInvalidSwapShake(reduceMotion: false))
        XCTAssertNotNil(MotionPolicy.invalidSwapShakeAnimation(reduceMotion: false))
        XCTAssertEqual(
            MotionPolicy.invalidSwapShakeOffset(progress: 0, isRejected: true, reduceMotion: false),
            0
        )
        XCTAssertEqual(
            MotionPolicy.invalidSwapShakeOffset(progress: 1.0 / 12.0, isRejected: true, reduceMotion: false),
            3,
            accuracy: 0.001
        )
        XCTAssertEqual(
            MotionPolicy.invalidSwapShakeOffset(progress: 1, isRejected: true, reduceMotion: false),
            0,
            accuracy: 0.001
        )
        XCTAssertEqual(
            MotionPolicy.invalidSwapShakeOffset(progress: 1.0 / 12.0, isRejected: false, reduceMotion: false),
            0
        )
    }

    func testReduceMotionKeepsInvalidSwapHighlightWithoutShake() {
        XCTAssertFalse(MotionPolicy.allowsInvalidSwapShake(reduceMotion: true))
        XCTAssertNil(MotionPolicy.invalidSwapShakeAnimation(reduceMotion: true))
        XCTAssertEqual(
            MotionPolicy.invalidSwapShakeOffset(progress: 1.0 / 12.0, isRejected: true, reduceMotion: true),
            0
        )
        XCTAssertTrue(MotionPolicy.showsInvalidSwapHighlight(isRejected: true, reduceMotion: true))
        XCTAssertFalse(MotionPolicy.showsInvalidSwapHighlight(isRejected: true, reduceMotion: false))
        XCTAssertFalse(MotionPolicy.showsInvalidSwapHighlight(isRejected: false, reduceMotion: true))
    }

    func testDragTokensStayCentralized() {
        XCTAssertEqual(MotionPolicy.dragAxisLockDistance, 8)
        XCTAssertEqual(MotionPolicy.dragInvalidMaxCells, 0.18)
        XCTAssertEqual(MotionPolicy.dragCancelThresholdFactor, 0.5)
        XCTAssertEqual(MotionPolicy.dragReturnSpringResponse, 0.22)
        XCTAssertEqual(MotionPolicy.dragReturnSpringDamping, 0.86)
        XCTAssertEqual(MotionPolicy.swipeThreshold(cell: 40), 18)
        XCTAssertEqual(MotionPolicy.swipeThreshold(cell: 80), 22.4, accuracy: 0.001)
    }

    func testDragAxisLocksAfterTravelAndIgnoresLaterDirectionChanges() {
        XCTAssertNil(
            MotionPolicy.resolvedDragAxis(
                translation: CGSize(width: 5, height: 2),
                lockedAxis: nil
            )
        )
        XCTAssertEqual(
            MotionPolicy.resolvedDragAxis(
                translation: CGSize(width: 9, height: 2),
                lockedAxis: nil
            ),
            .horizontal
        )
        XCTAssertEqual(
            MotionPolicy.resolvedDragAxis(
                translation: CGSize(width: 3, height: 20),
                lockedAxis: .horizontal
            ),
            .horizontal
        )
        XCTAssertEqual(
            MotionPolicy.activeDragAxis(
                translation: CGSize(width: 2, height: 6),
                lockedAxis: nil
            ),
            .vertical
        )
    }

    func testDragFollowAndResistanceOffsets() {
        XCTAssertEqual(
            MotionPolicy.dragProgress(axisDistance: 20, step: 40),
            0.5,
            accuracy: 0.001
        )
        XCTAssertEqual(
            MotionPolicy.dragFollowOffset(axisTranslation: 20, step: 40, reduceMotion: false),
            20,
            accuracy: 0.001
        )
        XCTAssertEqual(
            MotionPolicy.dragFollowOffset(axisTranslation: 80, step: 40, reduceMotion: false),
            40,
            accuracy: 0.001
        )
        XCTAssertEqual(
            MotionPolicy.dragFollowOffset(axisTranslation: -12, step: 40, reduceMotion: false),
            -12,
            accuracy: 0.001
        )

        let resisted = MotionPolicy.resistedDragOffset(
            axisTranslation: 40,
            cell: 50,
            reduceMotion: false
        )
        XCTAssertGreaterThan(resisted, 0)
        XCTAssertLessThan(resisted, 50 * MotionPolicy.dragInvalidMaxCells)
        XCTAssertEqual(
            MotionPolicy.resistedDragOffset(axisTranslation: 10_000, cell: 50, reduceMotion: false),
            50 * MotionPolicy.dragInvalidMaxCells,
            accuracy: 0.05
        )
    }

    func testDragReleaseCommitsCancelsOrTapsFromThresholdAndPeak() {
        let threshold: CGFloat = 18

        XCTAssertEqual(
            MotionPolicy.dragReleaseDecision(
                axisDistance: 10,
                peakDistance: 10,
                threshold: threshold,
                directionIsValid: true
            ),
            .tap
        )
        XCTAssertEqual(
            MotionPolicy.dragReleaseDecision(
                axisDistance: 18,
                peakDistance: 22,
                threshold: threshold,
                directionIsValid: true
            ),
            .commit
        )
        XCTAssertEqual(
            MotionPolicy.dragReleaseDecision(
                axisDistance: 8,
                peakDistance: 22,
                threshold: threshold,
                directionIsValid: true
            ),
            .cancel
        )
        XCTAssertEqual(
            MotionPolicy.dragReleaseDecision(
                axisDistance: 12,
                peakDistance: 22,
                threshold: threshold,
                directionIsValid: true
            ),
            .tap
        )
        XCTAssertEqual(
            MotionPolicy.dragReleaseDecision(
                axisDistance: 24,
                peakDistance: 24,
                threshold: threshold,
                directionIsValid: false
            ),
            .cancel
        )
        XCTAssertEqual(
            MotionPolicy.dragReleaseDecision(
                axisDistance: 10,
                peakDistance: 10,
                threshold: threshold,
                directionIsValid: false
            ),
            .tap
        )
        XCTAssertEqual(
            MotionPolicy.dragReleaseDecision(
                axisDistance: 4,
                peakDistance: 24,
                threshold: threshold,
                directionIsValid: false
            ),
            .cancel
        )
    }

    func testReduceMotionDisablesDragFollowOffsetsAndAnimations() {
        XCTAssertFalse(MotionPolicy.allowsDragFollow(reduceMotion: true))
        XCTAssertNil(MotionPolicy.dragReturnAnimation(reduceMotion: true))
        XCTAssertNil(MotionPolicy.dragCommitAnimation(reduceMotion: true))
        XCTAssertEqual(
            MotionPolicy.dragFollowOffset(axisTranslation: 24, step: 40, reduceMotion: true),
            0
        )
        XCTAssertEqual(
            MotionPolicy.resistedDragOffset(axisTranslation: 24, cell: 50, reduceMotion: true),
            0
        )
        XCTAssertEqual(
            MotionPolicy.dragOffset(axis: .horizontal, signedOffset: 16, reduceMotion: true),
            .zero
        )
        XCTAssertTrue(MotionPolicy.allowsDragFollow(reduceMotion: false))
        XCTAssertNotNil(MotionPolicy.dragReturnAnimation(reduceMotion: false))
        XCTAssertNotNil(MotionPolicy.dragCommitAnimation(reduceMotion: false))
    }

    func testBoardPositionSpringStaysSharedWithCascadeFalls() {
        XCTAssertEqual(MotionPolicy.boardPositionSpringResponse, 0.32)
        XCTAssertEqual(MotionPolicy.boardPositionSpringDamping, 0.78)
    }

    func testTopSegmentRefillFallsAsACompactStack() {
        XCTAssertEqual(MotionPolicy.spawnFallCells(segmentStartRow: 0, newGemCount: 1), 1)
        XCTAssertEqual(MotionPolicy.spawnFallCells(segmentStartRow: 0, newGemCount: 3), 3)
        XCTAssertEqual(MotionPolicy.spawnFallCells(segmentStartRow: 0, newGemCount: 0), 0)
        XCTAssertFalse(MotionPolicy.spawnFadesIn(segmentStartRow: 0))
        XCTAssertEqual(
            MotionPolicy.spawnFallOffset(cells: 3, step: 40, reduceMotion: false),
            -120,
            accuracy: 0.001
        )
        XCTAssertEqual(
            MotionPolicy.spawnInsertion(
                isCascadeSpawn: true,
                fallCells: 3,
                fadesIn: false,
                reduceMotion: false
            ),
            .fall(cells: 3, fadesIn: false)
        )
    }

    func testSegmentUnderStoneUsesAShortFadeDrop() {
        XCTAssertEqual(MotionPolicy.spawnFallUnderStoneCells, 1)
        XCTAssertEqual(MotionPolicy.spawnFallCells(segmentStartRow: 2, newGemCount: 3), 1)
        XCTAssertEqual(MotionPolicy.spawnFallCells(segmentStartRow: 4, newGemCount: 1), 1)
        XCTAssertTrue(MotionPolicy.spawnFadesIn(segmentStartRow: 2))
        XCTAssertEqual(
            MotionPolicy.spawnInsertion(
                isCascadeSpawn: true,
                fallCells: 1,
                fadesIn: true,
                reduceMotion: false
            ),
            .fall(cells: 1, fadesIn: true)
        )
    }

    func testReduceMotionFadesCascadeRefillWithoutFalling() {
        XCTAssertFalse(MotionPolicy.allowsSpawnFall(reduceMotion: true))
        XCTAssertEqual(
            MotionPolicy.spawnFallOffset(cells: 3, step: 40, reduceMotion: true),
            0
        )
        XCTAssertEqual(
            MotionPolicy.spawnInsertion(
                isCascadeSpawn: true,
                fallCells: 3,
                fadesIn: false,
                reduceMotion: true
            ),
            .fade
        )
        XCTAssertEqual(
            MotionPolicy.spawnInsertion(
                isCascadeSpawn: true,
                fallCells: 1,
                fadesIn: true,
                reduceMotion: true
            ),
            .fade
        )
        XCTAssertEqual(
            MotionPolicy.spawnInsertion(
                isCascadeSpawn: false,
                fallCells: 0,
                fadesIn: false,
                reduceMotion: false
            ),
            .identity
        )
        XCTAssertTrue(MotionPolicy.allowsSpawnFall(reduceMotion: false))
    }

    func testCascadeFallPauseFollowsDistanceAtComboOne() {
        XCTAssertEqual(
            MotionPolicy.cascadeFallPauseMilliseconds(distance: 1, combo: 1, reduceMotion: false),
            220
        )
        XCTAssertEqual(
            MotionPolicy.cascadeFallPauseMilliseconds(distance: 3, combo: 1, reduceMotion: false),
            310
        )
        XCTAssertEqual(
            MotionPolicy.cascadeFallPauseMilliseconds(distance: 6, combo: 1, reduceMotion: false),
            420
        )
    }

    func testCascadeFallPauseClampsDistanceAndComboFloor() {
        XCTAssertEqual(
            MotionPolicy.cascadeFallPauseMilliseconds(distance: 0, combo: 1, reduceMotion: false),
            220
        )
        XCTAssertEqual(
            MotionPolicy.cascadeFallPauseMilliseconds(distance: 8, combo: 1, reduceMotion: false),
            420
        )
        XCTAssertEqual(MotionPolicy.cascadeComboFactor(combo: 1), 1.0, accuracy: 0.0001)
        XCTAssertEqual(MotionPolicy.cascadeComboFactor(combo: 2), 0.88, accuracy: 0.0001)
        XCTAssertEqual(MotionPolicy.cascadeComboFactor(combo: 3), 0.7744, accuracy: 0.0001)
        XCTAssertEqual(MotionPolicy.cascadeComboFactor(combo: 4), 0.70, accuracy: 0.0001)
        XCTAssertEqual(MotionPolicy.cascadeComboFactor(combo: 5), 0.70, accuracy: 0.0001)
    }

    func testCascadePausesShortenWithCombo() {
        XCTAssertEqual(
            MotionPolicy.cascadeClearingPauseMilliseconds(combo: 1, reduceMotion: false),
            280
        )
        XCTAssertEqual(
            MotionPolicy.cascadeClearingPauseMilliseconds(combo: 2, reduceMotion: false),
            246
        )
        XCTAssertEqual(
            MotionPolicy.cascadeClearingPauseMilliseconds(combo: 3, reduceMotion: false),
            217
        )
        XCTAssertEqual(
            MotionPolicy.cascadeClearingPauseMilliseconds(combo: 5, reduceMotion: false),
            196
        )
        XCTAssertGreaterThanOrEqual(
            MotionPolicy.cascadeClearingPauseMilliseconds(combo: 5, reduceMotion: false),
            MotionPolicy.cascadeClearingMinMilliseconds
        )

        XCTAssertEqual(
            MotionPolicy.cascadeFallPauseMilliseconds(distance: 1, combo: 2, reduceMotion: false),
            194
        )
        XCTAssertEqual(
            MotionPolicy.cascadeFallPauseMilliseconds(distance: 3, combo: 2, reduceMotion: false),
            273
        )
        XCTAssertEqual(
            MotionPolicy.cascadeFallPauseMilliseconds(distance: 6, combo: 2, reduceMotion: false),
            370
        )
        XCTAssertEqual(
            MotionPolicy.cascadeFallPauseMilliseconds(distance: 1, combo: 3, reduceMotion: false),
            170
        )
        XCTAssertEqual(
            MotionPolicy.cascadeFallPauseMilliseconds(distance: 3, combo: 3, reduceMotion: false),
            240
        )
        XCTAssertEqual(
            MotionPolicy.cascadeFallPauseMilliseconds(distance: 6, combo: 3, reduceMotion: false),
            325
        )
        XCTAssertEqual(
            MotionPolicy.cascadeFallPauseMilliseconds(distance: 1, combo: 5, reduceMotion: false),
            154
        )
        XCTAssertEqual(
            MotionPolicy.cascadeFallPauseMilliseconds(distance: 3, combo: 5, reduceMotion: false),
            217
        )
        XCTAssertEqual(
            MotionPolicy.cascadeFallPauseMilliseconds(distance: 6, combo: 5, reduceMotion: false),
            294
        )
    }

    func testReduceMotionShortensCascadePausesAndKeepsLowerFloors() {
        XCTAssertEqual(MotionPolicy.cascadeReduceMotionFactor, 0.6)
        XCTAssertEqual(
            MotionPolicy.cascadeClearingPauseMilliseconds(combo: 1, reduceMotion: true),
            168
        )
        XCTAssertEqual(
            MotionPolicy.cascadeClearingPauseMilliseconds(combo: 5, reduceMotion: true),
            120
        )
        XCTAssertEqual(
            MotionPolicy.cascadeFallPauseMilliseconds(distance: 1, combo: 1, reduceMotion: true),
            140
        )
        XCTAssertEqual(
            MotionPolicy.cascadeFallPauseMilliseconds(distance: 3, combo: 1, reduceMotion: true),
            186
        )
        XCTAssertEqual(
            MotionPolicy.cascadeFallPauseMilliseconds(distance: 6, combo: 1, reduceMotion: true),
            252
        )
        XCTAssertEqual(
            MotionPolicy.cascadeFallPauseMilliseconds(distance: 1, combo: 3, reduceMotion: true),
            140
        )
        XCTAssertEqual(
            MotionPolicy.cascadePauseMilliseconds(100, reduceMotion: true, reduceMotionMinimum: 140),
            140
        )
        XCTAssertEqual(
            MotionPolicy.cascadePauseMilliseconds(280, reduceMotion: false, reduceMotionMinimum: 120),
            280
        )
    }

    func testSpecialBirthTokensStayCentralized() {
        XCTAssertEqual(MotionPolicy.specialBirthPopScale, 1.25)
        XCTAssertEqual(MotionPolicy.specialBirthRingDuration, 0.38)
        XCTAssertEqual(MotionPolicy.specialBirthDuration, 0.42)
        XCTAssertLessThan(MotionPolicy.specialBirthDuration, 0.45)
        XCTAssertEqual(MotionPolicy.specialBirthReduceMotionDuration, 0.30)
        XCTAssertEqual(MotionPolicy.specialBirthZIndex, 5)
        XCTAssertEqual(MotionPolicy.specialBirthEffectDuration(reduceMotion: false), 0.42)
        XCTAssertEqual(MotionPolicy.specialBirthEffectDuration(reduceMotion: true), 0.30)
    }

    func testSpecialBirthPopsFlashesAndExpandsRingWhenMotionIsAllowed() {
        XCTAssertTrue(MotionPolicy.allowsSpecialBirthPop(reduceMotion: false))
        XCTAssertTrue(MotionPolicy.allowsSpecialBirthRingExpansion(reduceMotion: false))
        XCTAssertTrue(MotionPolicy.allowsSpecialBirthFlash(reduceMotion: false))
        XCTAssertFalse(MotionPolicy.showsSpecialBirthStaticHighlight(reduceMotion: false))
        XCTAssertEqual(
            MotionPolicy.specialBirthPopScale(isRising: true, reduceMotion: false),
            1.25
        )
        XCTAssertEqual(
            MotionPolicy.specialBirthPopScale(isRising: false, reduceMotion: false),
            1
        )
        XCTAssertNotNil(MotionPolicy.specialBirthPopRiseAnimation(reduceMotion: false))
        XCTAssertNotNil(MotionPolicy.specialBirthPopSettleAnimation(reduceMotion: false))
        XCTAssertNotNil(MotionPolicy.specialBirthRingAnimation(reduceMotion: false))
        XCTAssertNotNil(MotionPolicy.specialBirthFlashAnimation(reduceMotion: false))
    }

    func testReduceMotionKeepsAStaticSpecialBirthHighlight() {
        XCTAssertFalse(MotionPolicy.allowsSpecialBirthPop(reduceMotion: true))
        XCTAssertFalse(MotionPolicy.allowsSpecialBirthRingExpansion(reduceMotion: true))
        XCTAssertFalse(MotionPolicy.allowsSpecialBirthFlash(reduceMotion: true))
        XCTAssertTrue(MotionPolicy.showsSpecialBirthStaticHighlight(reduceMotion: true))
        XCTAssertEqual(
            MotionPolicy.specialBirthPopScale(isRising: true, reduceMotion: true),
            1
        )
        XCTAssertNil(MotionPolicy.specialBirthPopRiseAnimation(reduceMotion: true))
        XCTAssertNil(MotionPolicy.specialBirthPopSettleAnimation(reduceMotion: true))
        XCTAssertNil(MotionPolicy.specialBirthRingAnimation(reduceMotion: true))
        XCTAssertNil(MotionPolicy.specialBirthFlashAnimation(reduceMotion: true))
        XCTAssertEqual(MotionPolicy.specialBirthEffectDuration(reduceMotion: true), 0.30)
    }

    func testSpecialActivationTokensStayCentralized() {
        XCTAssertEqual(MotionPolicy.specialActivationDuration, 0.38)
        XCTAssertEqual(MotionPolicy.specialActivationReduceMotionDuration, 0.30)
        XCTAssertEqual(MotionPolicy.specialActivationBeamThickness, 0.5)
        XCTAssertEqual(MotionPolicy.specialActivationZIndex, 4.5)
        XCTAssertEqual(MotionPolicy.specialActivationEffectDuration(reduceMotion: false), 0.38)
        XCTAssertEqual(MotionPolicy.specialActivationEffectDuration(reduceMotion: true), 0.30)
        XCTAssertLessThan(MotionPolicy.specialActivationZIndex, MotionPolicy.specialBirthZIndex)
    }

    func testSpecialActivationBeamsAndRingsPlayWhenMotionIsAllowed() {
        XCTAssertTrue(MotionPolicy.allowsSpecialActivationBeamMotion(reduceMotion: false))
        XCTAssertTrue(MotionPolicy.allowsSpecialActivationRingExpansion(reduceMotion: false))
        XCTAssertFalse(MotionPolicy.showsSpecialActivationStaticHighlight(reduceMotion: false))
        XCTAssertNotNil(MotionPolicy.specialActivationAnimation(reduceMotion: false))
        XCTAssertNotNil(MotionPolicy.specialActivationBombFlashAnimation(reduceMotion: false))
        XCTAssertEqual(
            MotionPolicy.specialActivationOpacity(eventCount: 1, reduceMotion: false),
            MotionPolicy.specialActivationBaseOpacity,
            accuracy: 0.0001
        )
    }

    func testManySimultaneousActivationsLowerEachEffectOpacity() {
        let single = MotionPolicy.specialActivationOpacity(eventCount: 1, reduceMotion: false)
        let pair = MotionPolicy.specialActivationOpacity(eventCount: 2, reduceMotion: false)
        let pack = MotionPolicy.specialActivationOpacity(eventCount: 5, reduceMotion: false)
        XCTAssertGreaterThan(single, pair)
        XCTAssertGreaterThan(pair, pack)
        XCTAssertGreaterThanOrEqual(pack, MotionPolicy.specialActivationMinOpacity)
        XCTAssertEqual(
            MotionPolicy.specialActivationOpacity(eventCount: 0, reduceMotion: false),
            single,
            accuracy: 0.0001
        )
    }

    func testReduceMotionKeepsAStaticSpecialActivationHighlight() {
        XCTAssertFalse(MotionPolicy.allowsSpecialActivationBeamMotion(reduceMotion: true))
        XCTAssertFalse(MotionPolicy.allowsSpecialActivationRingExpansion(reduceMotion: true))
        XCTAssertTrue(MotionPolicy.showsSpecialActivationStaticHighlight(reduceMotion: true))
        XCTAssertNil(MotionPolicy.specialActivationAnimation(reduceMotion: true))
        XCTAssertNil(MotionPolicy.specialActivationBombFlashAnimation(reduceMotion: true))
        XCTAssertEqual(MotionPolicy.specialActivationEffectDuration(reduceMotion: true), 0.30)
        XCTAssertEqual(
            MotionPolicy.specialActivationOpacity(eventCount: 1, reduceMotion: true),
            MotionPolicy.specialActivationReduceMotionOpacity,
            accuracy: 0.0001
        )
        XCTAssertLessThan(
            MotionPolicy.specialActivationOpacity(eventCount: 5, reduceMotion: true),
            MotionPolicy.specialActivationOpacity(eventCount: 1, reduceMotion: true)
        )
    }

    func testObstacleHitTokensStayCentralized() {
        XCTAssertEqual(MotionPolicy.obstacleHitDuration, 0.38)
        XCTAssertEqual(MotionPolicy.obstacleHitReduceMotionDuration, 0.30)
        XCTAssertEqual(MotionPolicy.obstacleHitZIndex, 4.2)
        XCTAssertEqual(MotionPolicy.obstacleHitEffectDuration(reduceMotion: false), 0.38)
        XCTAssertEqual(MotionPolicy.obstacleHitEffectDuration(reduceMotion: true), 0.30)
        XCTAssertLessThan(MotionPolicy.obstacleHitZIndex, MotionPolicy.specialActivationZIndex)
        XCTAssertLessThan(MotionPolicy.specialActivationZIndex, MotionPolicy.specialBirthZIndex)
        XCTAssertGreaterThan(
            MotionPolicy.obstacleHitStoneDestroyShakeAmplitude,
            MotionPolicy.obstacleHitStoneShakeAmplitude
        )
    }

    func testObstacleHitsShakeTrembleAndThrowFragmentsWhenMotionIsAllowed() {
        XCTAssertTrue(MotionPolicy.allowsObstacleHitShake(reduceMotion: false))
        XCTAssertTrue(MotionPolicy.allowsObstacleHitFragments(reduceMotion: false))
        XCTAssertTrue(MotionPolicy.allowsObstacleHitTremble(reduceMotion: false))
        XCTAssertFalse(MotionPolicy.showsObstacleHitStaticHighlight(reduceMotion: false))
        XCTAssertNotNil(MotionPolicy.obstacleHitAnimation(reduceMotion: false))
        XCTAssertEqual(
            MotionPolicy.obstacleHitShakeAmplitude(kind: .ice, outcome: .damaged, reduceMotion: false),
            0
        )
        XCTAssertEqual(
            MotionPolicy.obstacleHitShakeAmplitude(kind: .chain, outcome: .broken, reduceMotion: false),
            MotionPolicy.obstacleHitChainTrembleAmplitude
        )
        XCTAssertEqual(
            MotionPolicy.obstacleHitShakeAmplitude(kind: .stone, outcome: .damaged, reduceMotion: false),
            MotionPolicy.obstacleHitStoneShakeAmplitude
        )
        XCTAssertEqual(
            MotionPolicy.obstacleHitShakeAmplitude(kind: .stone, outcome: .destroyed, reduceMotion: false),
            MotionPolicy.obstacleHitStoneDestroyShakeAmplitude
        )
        XCTAssertEqual(
            MotionPolicy.obstacleHitShakeOffset(
                progress: 0,
                kind: .stone,
                outcome: .damaged,
                reduceMotion: false
            ),
            0
        )
        XCTAssertEqual(
            MotionPolicy.obstacleHitOpacity(eventCount: 1, reduceMotion: false),
            MotionPolicy.obstacleHitBaseOpacity,
            accuracy: 0.0001
        )
    }

    func testManySimultaneousObstacleHitsLowerEachEffectOpacity() {
        let single = MotionPolicy.obstacleHitOpacity(eventCount: 1, reduceMotion: false)
        let pair = MotionPolicy.obstacleHitOpacity(eventCount: 2, reduceMotion: false)
        let pack = MotionPolicy.obstacleHitOpacity(eventCount: 6, reduceMotion: false)
        XCTAssertGreaterThan(single, pair)
        XCTAssertGreaterThan(pair, pack)
        XCTAssertGreaterThanOrEqual(pack, MotionPolicy.obstacleHitMinOpacity)
        XCTAssertEqual(
            MotionPolicy.obstacleHitOpacity(eventCount: 0, reduceMotion: false),
            single,
            accuracy: 0.0001
        )
    }

    func testReduceMotionKeepsAStaticObstacleHitHighlight() {
        XCTAssertFalse(MotionPolicy.allowsObstacleHitShake(reduceMotion: true))
        XCTAssertFalse(MotionPolicy.allowsObstacleHitFragments(reduceMotion: true))
        XCTAssertFalse(MotionPolicy.allowsObstacleHitTremble(reduceMotion: true))
        XCTAssertTrue(MotionPolicy.showsObstacleHitStaticHighlight(reduceMotion: true))
        XCTAssertNil(MotionPolicy.obstacleHitAnimation(reduceMotion: true))
        XCTAssertEqual(MotionPolicy.obstacleHitEffectDuration(reduceMotion: true), 0.30)
        XCTAssertEqual(
            MotionPolicy.obstacleHitShakeAmplitude(kind: .stone, outcome: .destroyed, reduceMotion: true),
            0
        )
        XCTAssertEqual(
            MotionPolicy.obstacleHitShakeOffset(
                progress: 0.2,
                kind: .chain,
                outcome: .resisted,
                reduceMotion: true
            ),
            0
        )
        XCTAssertEqual(
            MotionPolicy.obstacleHitOpacity(eventCount: 1, reduceMotion: true),
            MotionPolicy.obstacleHitReduceMotionOpacity,
            accuracy: 0.0001
        )
        XCTAssertLessThan(
            MotionPolicy.obstacleHitOpacity(eventCount: 6, reduceMotion: true),
            MotionPolicy.obstacleHitOpacity(eventCount: 1, reduceMotion: true)
        )
    }

    func testComboBadgeScaleAndColorGrowUntilComboFive() {
        XCTAssertFalse(MotionPolicy.showsComboBadge(combo: 1))
        XCTAssertTrue(MotionPolicy.showsComboBadge(combo: 2))
        XCTAssertEqual(MotionPolicy.comboBadgeScale(combo: 2, reduceMotion: false), 1.00)
        XCTAssertEqual(MotionPolicy.comboBadgeScale(combo: 3, reduceMotion: false), 1.12)
        XCTAssertEqual(MotionPolicy.comboBadgeScale(combo: 4, reduceMotion: false), 1.24)
        XCTAssertEqual(MotionPolicy.comboBadgeScale(combo: 5, reduceMotion: false), 1.36)
        XCTAssertEqual(MotionPolicy.comboBadgeScale(combo: 8, reduceMotion: false), 1.36)
        XCTAssertEqual(MotionPolicy.comboBadgeTint(combo: 2), MotionPolicy.comboBadgeTintCombo2)
        XCTAssertEqual(MotionPolicy.comboBadgeTint(combo: 3), MotionPolicy.comboBadgeTintCombo3)
        XCTAssertEqual(MotionPolicy.comboBadgeTint(combo: 4), MotionPolicy.comboBadgeTintCombo4)
        XCTAssertEqual(MotionPolicy.comboBadgeTint(combo: 5), MotionPolicy.comboBadgeTintCombo5)
        XCTAssertEqual(MotionPolicy.comboBadgeTint(combo: 9), MotionPolicy.comboBadgeTintCombo5)
        XCTAssertGreaterThan(MotionPolicy.comboBadgeTintCombo2.green, MotionPolicy.comboBadgeTintCombo3.green)
        XCTAssertGreaterThan(MotionPolicy.comboBadgeTintCombo3.green, MotionPolicy.comboBadgeTintCombo4.green)
        XCTAssertGreaterThan(MotionPolicy.comboBadgeTintCombo4.green, MotionPolicy.comboBadgeTintCombo5.green)
        XCTAssertEqual(MotionPolicy.comboBadgeDuration, 0.65)
        XCTAssertGreaterThan(MotionPolicy.comboBadgeZIndex, 6)
    }

    func testBoardPunchDeepensFromComboTwoToTheFloor() {
        XCTAssertEqual(MotionPolicy.boardPunchScale(combo: 1), 0.978)
        XCTAssertEqual(MotionPolicy.boardPunchScale(combo: 2), 0.97225, accuracy: 0.0001)
        XCTAssertEqual(MotionPolicy.boardPunchScale(combo: 3), 0.9665, accuracy: 0.0001)
        XCTAssertEqual(MotionPolicy.boardPunchScale(combo: 4), 0.96075, accuracy: 0.0001)
        XCTAssertEqual(MotionPolicy.boardPunchScale(combo: 5), 0.955)
        XCTAssertEqual(MotionPolicy.boardPunchScale(combo: 8), 0.955)
        XCTAssertEqual(
            MotionPolicy.boardScale(punching: true, combo: 5, reduceMotion: false),
            0.955
        )
        XCTAssertLessThan(
            MotionPolicy.boardPunchScale(combo: 2),
            MotionPolicy.boardPunchScale(combo: 1)
        )
    }

    func testComboPointsStaySmallerAtComboOne() {
        XCTAssertEqual(MotionPolicy.comboPointsScale(combo: 1, reduceMotion: false), 0.86)
        XCTAssertEqual(MotionPolicy.comboPointsScale(combo: 3, reduceMotion: false), 1)
        XCTAssertEqual(MotionPolicy.comboPointsOpacity(combo: 1), 0.72)
        XCTAssertEqual(MotionPolicy.comboPointsOpacity(combo: 2), 1)
        XCTAssertEqual(MotionPolicy.comboPointsFontSize(combo: 1, reduceMotion: false), 13)
        XCTAssertEqual(MotionPolicy.comboPointsFontSize(combo: 4, reduceMotion: false), 16)
    }

    func testReduceMotionKeepsComboFeedbackOnAFadeWithoutPopRiseOrPunch() {
        XCTAssertFalse(MotionPolicy.allowsComboBadgePop(reduceMotion: true))
        XCTAssertFalse(MotionPolicy.allowsComboBadgeRise(reduceMotion: true))
        XCTAssertFalse(MotionPolicy.allowsComboPointsRise(reduceMotion: true))
        XCTAssertNil(MotionPolicy.comboBadgePopAnimation(reduceMotion: true))
        XCTAssertEqual(MotionPolicy.comboBadgeScale(combo: 2, reduceMotion: true), 1)
        XCTAssertEqual(MotionPolicy.comboBadgeScale(combo: 5, reduceMotion: true), 1)
        XCTAssertEqual(MotionPolicy.comboPointsScale(combo: 1, reduceMotion: true), 1)
        XCTAssertEqual(MotionPolicy.comboPointsScale(combo: 5, reduceMotion: true), 1)
        XCTAssertEqual(MotionPolicy.comboPointsFontSize(combo: 1, reduceMotion: true), 16)
        XCTAssertEqual(MotionPolicy.comboBadgeExitOffset(reduceMotion: true), 0)
        XCTAssertEqual(MotionPolicy.comboPointsExitOffset(reduceMotion: true), 0)
        XCTAssertEqual(MotionPolicy.boardScale(punching: true, combo: 5, reduceMotion: true), 1)
        XCTAssertEqual(MotionPolicy.comboBadgeTint(combo: 5), MotionPolicy.comboBadgeTintCombo5)
        XCTAssertEqual(
            MotionPolicy.comboBadgeHoldDuration(reduceMotion: true),
            MotionPolicy.comboBadgeDuration - MotionPolicy.comboBadgeFadeDuration
        )
    }

    func testNormalMotionPopsAndLiftsTheComboBadge() {
        XCTAssertTrue(MotionPolicy.allowsComboBadgePop(reduceMotion: false))
        XCTAssertTrue(MotionPolicy.allowsComboBadgeRise(reduceMotion: false))
        XCTAssertTrue(MotionPolicy.allowsComboPointsRise(reduceMotion: false))
        XCTAssertNotNil(MotionPolicy.comboBadgePopAnimation(reduceMotion: false))
        XCTAssertEqual(MotionPolicy.comboBadgeExitOffset(reduceMotion: false), -8)
        XCTAssertEqual(MotionPolicy.comboPointsExitOffset(reduceMotion: false), -14)
        XCTAssertEqual(
            MotionPolicy.comboBadgeHoldDuration(reduceMotion: false),
            MotionPolicy.comboBadgeDuration - MotionPolicy.comboBadgeExitDuration
        )
    }

    func testLevelEntranceTokensStayCentralized() {
        XCTAssertEqual(MotionPolicy.levelEntranceColumnDelayMilliseconds, 55)
        XCTAssertEqual(MotionPolicy.levelEntranceAbbreviatedColumnDelayMilliseconds, 35)
        XCTAssertEqual(MotionPolicy.levelEntranceFallMilliseconds, 650)
        XCTAssertEqual(MotionPolicy.levelEntranceAbbreviatedFallMilliseconds, 450)
        XCTAssertEqual(MotionPolicy.levelEntranceReduceMotionMilliseconds, 200)
        XCTAssertEqual(MotionPolicy.objectiveBannerMilliseconds, 1_200)
        XCTAssertTrue(MotionPolicy.showsObjectiveBanner(kind: .full))
        XCTAssertFalse(MotionPolicy.showsObjectiveBanner(kind: .abbreviated))
        XCTAssertFalse(MotionPolicy.showsObjectiveBanner(kind: .none))
    }

    func testFullLevelEntranceFinishesInAboutOneThousandThirtyFiveMilliseconds() {
        let duration = MotionPolicy.levelEntranceDurationMilliseconds(
            columns: 8,
            kind: .full,
            reduceMotion: false
        )
        XCTAssertEqual(duration, 7 * 55 + 650)
        XCTAssertEqual(duration, 1_035)
        XCTAssertGreaterThanOrEqual(MotionPolicy.objectiveBannerMilliseconds, duration)
        XCTAssertEqual(
            MotionPolicy.levelEntranceInputUnlockMilliseconds(
                columns: 8,
                kind: .full,
                reduceMotion: false
            ),
            duration
        )
    }

    func testRestartEntranceIsSlowerThanTheOldAbbreviatedDealAndHasNoBanner() {
        let abbreviated = MotionPolicy.levelEntranceDurationMilliseconds(
            columns: 8,
            kind: .abbreviated,
            reduceMotion: false
        )
        XCTAssertEqual(abbreviated, 7 * 35 + 450)
        XCTAssertEqual(abbreviated, 695)
        XCTAssertFalse(MotionPolicy.showsObjectiveBanner(kind: .abbreviated))
    }

    func testNewEntranceTokenKeepsEveryColumnUnsettledUntilThisDealStarts() {
        XCTAssertFalse(MotionPolicy.canStartLevelEntranceFalls(step: 0))
        XCTAssertTrue(MotionPolicy.canStartLevelEntranceFalls(step: 42))
        XCTAssertFalse(
            MotionPolicy.isLevelEntranceColumnSettled(
                isEntering: true,
                column: 0,
                sessionToken: 1,
                entranceToken: 2,
                settledColumns: [0, 1, 2, 3, 4, 5, 6, 7]
            )
        )
        XCTAssertFalse(
            MotionPolicy.isLevelEntranceColumnSettled(
                isEntering: true,
                column: 0,
                sessionToken: 2,
                entranceToken: 2,
                settledColumns: []
            )
        )
        XCTAssertTrue(
            MotionPolicy.isLevelEntranceColumnSettled(
                isEntering: true,
                column: 0,
                sessionToken: 2,
                entranceToken: 2,
                settledColumns: [0]
            )
        )
        XCTAssertTrue(
            MotionPolicy.isLevelEntranceColumnSettled(
                isEntering: false,
                column: 0,
                sessionToken: 2,
                entranceToken: 2,
                settledColumns: []
            )
        )
    }

    func testReduceMotionFadesTheLevelEntranceWithoutFalling() {
        XCTAssertFalse(MotionPolicy.allowsLevelEntranceFall(reduceMotion: true))
        XCTAssertEqual(
            MotionPolicy.levelEntranceDurationMilliseconds(
                columns: 8,
                kind: .full,
                reduceMotion: true
            ),
            200
        )
        XCTAssertEqual(
            MotionPolicy.levelEntranceFallCells(
                row: 3,
                rows: 8,
                stoneRows: [],
                reduceMotion: true
            ),
            0
        )
        XCTAssertTrue(
            MotionPolicy.levelEntranceFadesIn(row: 3, stoneRows: [], reduceMotion: true)
        )
        XCTAssertEqual(
            MotionPolicy.levelEntranceStoneScale(visible: false, reduceMotion: true),
            1
        )
    }

    func testLevelEntranceKeepsGemsFromCrossingStones() {
        let stones: Set<Int> = [3]
        XCTAssertEqual(
            MotionPolicy.levelEntranceFallCells(
                row: 1,
                rows: 8,
                stoneRows: stones,
                reduceMotion: false
            ),
            3
        )
        XCTAssertFalse(
            MotionPolicy.levelEntranceFadesIn(row: 1, stoneRows: stones, reduceMotion: false)
        )
        XCTAssertEqual(
            MotionPolicy.levelEntranceFallCells(
                row: 5,
                rows: 8,
                stoneRows: stones,
                reduceMotion: false
            ),
            MotionPolicy.spawnFallUnderStoneCells
        )
        XCTAssertTrue(
            MotionPolicy.levelEntranceFadesIn(row: 5, stoneRows: stones, reduceMotion: false)
        )
        XCTAssertEqual(
            MotionPolicy.levelEntranceStoneScale(visible: false, reduceMotion: false),
            MotionPolicy.levelEntranceStoneStartScale
        )
    }

    func testVictorySequenceTokensStayCentralized() {
        XCTAssertEqual(MotionPolicy.victoryBoardGlowMilliseconds, 350)
        XCTAssertEqual(MotionPolicy.victoryScoreCountMilliseconds, 900)
        XCTAssertEqual(MotionPolicy.victoryStarIntervalMilliseconds, 280)
        XCTAssertEqual(MotionPolicy.victoryStarSettleMilliseconds, 280)
        XCTAssertEqual(MotionPolicy.victoryChromeHoldMilliseconds, 350)
        XCTAssertEqual(MotionPolicy.victoryChromeFadeMilliseconds, 200)
        XCTAssertTrue(MotionPolicy.allowsVictoryStarPop(reduceMotion: false))
        XCTAssertEqual(
            MotionPolicy.victoryStarScale(filled: true, bouncing: true, reduceMotion: false),
            MotionPolicy.victoryStarPopScale
        )
    }

    func testVictorySequenceLastsAboutEighteenHundredMillisecondsAtThreeStars() {
        XCTAssertEqual(
            MotionPolicy.victorySequenceDurationMilliseconds(earnedStars: 1, reduceMotion: false),
            1_800
        )
        XCTAssertEqual(
            MotionPolicy.victorySequenceDurationMilliseconds(earnedStars: 2, reduceMotion: false),
            1_800
        )
        let duration = MotionPolicy.victorySequenceDurationMilliseconds(
            earnedStars: 3,
            reduceMotion: false
        )
        XCTAssertEqual(duration, 350 + 900 + 350 + 200)
        XCTAssertEqual(duration, 1_800)
        XCTAssertEqual(
            MotionPolicy.victoryDisplayedScore(
                elapsedMilliseconds: 0,
                total: 1_200,
                reduceMotion: false
            ),
            0
        )
        XCTAssertEqual(
            MotionPolicy.victoryDisplayedScore(
                elapsedMilliseconds: 900,
                total: 1_200,
                reduceMotion: false
            ),
            1_200
        )
    }

    func testReduceMotionFadesVictoryWithoutPopsAndKeepsTheFinalScore() {
        XCTAssertFalse(MotionPolicy.allowsVictoryStarPop(reduceMotion: true))
        XCTAssertFalse(MotionPolicy.allowsVictoryChromePop(reduceMotion: true))
        XCTAssertEqual(
            MotionPolicy.victoryStarScale(filled: true, bouncing: true, reduceMotion: true),
            1
        )
        XCTAssertEqual(
            MotionPolicy.victoryChromeScale(visible: false, reduceMotion: true),
            1
        )
        XCTAssertEqual(
            MotionPolicy.victoryDisplayedScore(
                elapsedMilliseconds: 0,
                total: 1_200,
                reduceMotion: true
            ),
            1_200
        )
        XCTAssertEqual(
            MotionPolicy.victorySequenceDurationMilliseconds(earnedStars: 3, reduceMotion: true),
            MotionPolicy.victoryReduceMotionFadeMilliseconds * 3
        )
    }

    func testDefeatSequenceDesaturatesTheBoardThenShowsButtons() {
        XCTAssertEqual(MotionPolicy.defeatBoardFadeMilliseconds, 500)
        XCTAssertTrue(MotionPolicy.allowsDefeatDesaturation(reduceMotion: false))
        XCTAssertEqual(
            MotionPolicy.defeatBoardSaturation(active: true, reduceMotion: false),
            MotionPolicy.defeatBoardSaturation
        )
        XCTAssertEqual(
            MotionPolicy.defeatBoardBrightness(active: true, reduceMotion: false),
            MotionPolicy.defeatBoardBrightness
        )
        XCTAssertEqual(
            MotionPolicy.defeatSequenceDurationMilliseconds(reduceMotion: false),
            MotionPolicy.defeatButtonsDelayMilliseconds + MotionPolicy.defeatFadeMilliseconds
        )
    }

    func testReduceMotionFadesDefeatWithoutAnimatedDesaturation() {
        XCTAssertFalse(MotionPolicy.allowsDefeatDesaturation(reduceMotion: true))
        XCTAssertEqual(MotionPolicy.defeatBoardSaturation(active: true, reduceMotion: true), 1)
        XCTAssertEqual(MotionPolicy.defeatBoardBrightness(active: true, reduceMotion: true), 0)
        XCTAssertEqual(
            MotionPolicy.defeatSequenceDurationMilliseconds(reduceMotion: true),
            MotionPolicy.defeatFadeMilliseconds * 2
        )
    }

    func testScreenNavigationUsesAnOpaqueSlideAndAShorterReduceMotionFade() {
        XCTAssertEqual(MotionPolicy.screenTransitionMilliseconds, 320)
        XCTAssertEqual(MotionPolicy.screenTransitionReduceMotionMilliseconds, 200)
        XCTAssertEqual(MotionPolicy.screenTransitionParallaxFraction, 0.30)
        XCTAssertEqual(MotionPolicy.screenTransitionDurationMilliseconds(reduceMotion: false), 320)
        XCTAssertEqual(MotionPolicy.screenTransitionDurationMilliseconds(reduceMotion: true), 200)
        XCTAssertTrue(MotionPolicy.allowsScreenTransitionSlide(reduceMotion: false))
        XCTAssertFalse(MotionPolicy.allowsScreenTransitionSlide(reduceMotion: true))
        XCTAssertTrue(MotionPolicy.screenTransitionBlocksInput(isTransitioning: true))
        XCTAssertFalse(MotionPolicy.screenTransitionBlocksInput(isTransitioning: false))
    }

    func testForwardScreenTransitionSlidesTheIncomingPageOverAnOpaqueUnderPage() {
        let width: CGFloat = 390
        XCTAssertEqual(
            MotionPolicy.screenTransitionOpacity(role: .incoming, progress: 0, reduceMotion: false),
            1
        )
        XCTAssertEqual(
            MotionPolicy.screenTransitionOpacity(role: .outgoing, progress: 0.4, reduceMotion: false),
            1
        )
        XCTAssertEqual(
            MotionPolicy.screenTransitionOffsetX(
                role: .incoming,
                direction: .forward,
                progress: 0,
                width: width,
                reduceMotion: false
            ),
            width
        )
        XCTAssertEqual(
            MotionPolicy.screenTransitionOffsetX(
                role: .incoming,
                direction: .forward,
                progress: 1,
                width: width,
                reduceMotion: false
            ),
            0
        )
        XCTAssertEqual(
            MotionPolicy.screenTransitionOffsetX(
                role: .outgoing,
                direction: .forward,
                progress: 0,
                width: width,
                reduceMotion: false
            ),
            0
        )
        XCTAssertEqual(
            MotionPolicy.screenTransitionOffsetX(
                role: .outgoing,
                direction: .forward,
                progress: 1,
                width: width,
                reduceMotion: false
            ),
            -width * MotionPolicy.screenTransitionParallaxFraction
        )
        XCTAssertEqual(
            MotionPolicy.screenTransitionZIndex(role: .incoming, direction: .forward),
            1
        )
        XCTAssertEqual(
            MotionPolicy.screenTransitionZIndex(role: .outgoing, direction: .forward),
            0
        )
        XCTAssertTrue(
            MotionPolicy.showsScreenTransitionEdgeShadow(
                role: .incoming,
                direction: .forward,
                reduceMotion: false
            )
        )
        XCTAssertFalse(
            MotionPolicy.showsScreenTransitionEdgeShadow(
                role: .outgoing,
                direction: .forward,
                reduceMotion: false
            )
        )
        XCTAssertTrue(
            MotionPolicy.screenTransitionCoversContainer(
                direction: .forward,
                progress: 0.5,
                width: width,
                reduceMotion: false
            )
        )
    }

    func testBackScreenTransitionSlidesTheOutgoingPageOffAnOpaqueUnderPage() {
        let width: CGFloat = 1_024
        XCTAssertEqual(
            MotionPolicy.screenTransitionOpacity(role: .outgoing, progress: 0.3, reduceMotion: false),
            1
        )
        XCTAssertEqual(
            MotionPolicy.screenTransitionOpacity(role: .incoming, progress: 0.3, reduceMotion: false),
            1
        )
        XCTAssertEqual(
            MotionPolicy.screenTransitionOffsetX(
                role: .outgoing,
                direction: .back,
                progress: 0,
                width: width,
                reduceMotion: false
            ),
            0
        )
        XCTAssertEqual(
            MotionPolicy.screenTransitionOffsetX(
                role: .outgoing,
                direction: .back,
                progress: 1,
                width: width,
                reduceMotion: false
            ),
            width
        )
        XCTAssertEqual(
            MotionPolicy.screenTransitionOffsetX(
                role: .incoming,
                direction: .back,
                progress: 0,
                width: width,
                reduceMotion: false
            ),
            -width * MotionPolicy.screenTransitionParallaxFraction
        )
        XCTAssertEqual(
            MotionPolicy.screenTransitionOffsetX(
                role: .incoming,
                direction: .back,
                progress: 1,
                width: width,
                reduceMotion: false
            ),
            0
        )
        XCTAssertEqual(
            MotionPolicy.screenTransitionZIndex(role: .outgoing, direction: .back),
            1
        )
        XCTAssertEqual(
            MotionPolicy.screenTransitionZIndex(role: .incoming, direction: .back),
            0
        )
        XCTAssertTrue(
            MotionPolicy.showsScreenTransitionEdgeShadow(
                role: .outgoing,
                direction: .back,
                reduceMotion: false
            )
        )
        XCTAssertTrue(
            MotionPolicy.screenTransitionCoversContainer(
                direction: .back,
                progress: 0.5,
                width: width,
                reduceMotion: false
            )
        )
    }

    func testReduceMotionScreenTransitionFadesSequentiallyWithoutSliding() {
        XCTAssertEqual(
            MotionPolicy.screenTransitionOffsetX(
                role: .incoming,
                direction: .forward,
                progress: 0.4,
                width: 390,
                reduceMotion: true
            ),
            0
        )
        XCTAssertEqual(
            MotionPolicy.screenTransitionOpacity(role: .outgoing, progress: 0, reduceMotion: true),
            1
        )
        XCTAssertEqual(
            MotionPolicy.screenTransitionOpacity(role: .incoming, progress: 0, reduceMotion: true),
            0
        )
        XCTAssertEqual(
            MotionPolicy.screenTransitionOpacity(role: .outgoing, progress: 0.25, reduceMotion: true),
            0.5
        )
        XCTAssertEqual(
            MotionPolicy.screenTransitionOpacity(role: .incoming, progress: 0.25, reduceMotion: true),
            0
        )
        XCTAssertEqual(
            MotionPolicy.screenTransitionOpacity(role: .outgoing, progress: 0.5, reduceMotion: true),
            0
        )
        XCTAssertEqual(
            MotionPolicy.screenTransitionOpacity(role: .incoming, progress: 0.5, reduceMotion: true),
            0
        )
        XCTAssertEqual(
            MotionPolicy.screenTransitionOpacity(role: .outgoing, progress: 0.75, reduceMotion: true),
            0
        )
        XCTAssertEqual(
            MotionPolicy.screenTransitionOpacity(role: .incoming, progress: 0.75, reduceMotion: true),
            0.5
        )
        XCTAssertEqual(
            MotionPolicy.screenTransitionOpacity(role: .incoming, progress: 1, reduceMotion: true),
            1
        )
        XCTAssertFalse(
            MotionPolicy.showsScreenTransitionEdgeShadow(
                role: .incoming,
                direction: .forward,
                reduceMotion: true
            )
        )
    }
}
