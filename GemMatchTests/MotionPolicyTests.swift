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
}
