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
}
