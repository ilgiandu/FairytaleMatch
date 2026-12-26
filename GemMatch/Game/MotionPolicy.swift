import SwiftUI

/// Central motion values and Reduce Motion decisions for board selection, idle hint, match punch, button press, invalid-swap reject, gem drag, cascade refill, cascade pauses, special-gem birth, special activation, obstacle hits, cascade combo feedback, level entrance, the victory reward sequence, the defeat sequence, and opaque screen-to-screen navigation.
enum MotionPolicy {
    /// Shared board spring for gem position changes, including cascade falls and refill drops.
    static let boardPositionSpringResponse: Double = 0.32
    static let boardPositionSpringDamping: Double = 0.78

    static var boardPositionAnimation: Animation {
        .spring(response: boardPositionSpringResponse, dampingFraction: boardPositionSpringDamping)
    }

    static let selectionScale: CGFloat = 1.06
    static let hintScale: CGFloat = 1.02
    /// Unused by current board themes; kept so the previous fallback scales stay identical.
    static let fallbackSelectionScale: CGFloat = 1.08
    static let fallbackHintScale: CGFloat = 1.05

    static let selectionSpringResponse: Double = 0.28
    static let selectionSpringDamping: Double = 0.7
    static let reducedSelectionDuration: Double = 0.15

    static let hintPulseMinOpacity: Double = 0.82
    static let hintPulseDuration: Double = 0.85

    static let boardPunchScale: CGFloat = 0.978
    static let boardPunchSpringResponse: Double = 0.16
    static let boardPunchSpringDamping: Double = 0.52
    static let boardPunchHold: TimeInterval = 0.09

    static func gemRestScale(
        theme: BoardTheme,
        isSelected: Bool,
        isHinted: Bool
    ) -> CGFloat {
        let usesTrayTokens = theme == .gems || theme == .marineRelics
        if isSelected {
            return usesTrayTokens ? selectionScale : fallbackSelectionScale
        }
        if isHinted {
            return usesTrayTokens ? hintScale : fallbackHintScale
        }
        return 1
    }

    static func selectionAnimation(reduceMotion: Bool) -> Animation {
        if reduceMotion {
            return .easeInOut(duration: reducedSelectionDuration)
        }
        return .spring(response: selectionSpringResponse, dampingFraction: selectionSpringDamping)
    }

    static func hintPulseAnimation(reduceMotion: Bool) -> Animation? {
        guard allowsHintPulse(reduceMotion: reduceMotion) else { return nil }
        return .easeInOut(duration: hintPulseDuration).repeatForever(autoreverses: true)
    }

    static func allowsHintPulse(reduceMotion: Bool) -> Bool {
        !reduceMotion
    }

    static func hintOpacity(isActive: Bool, pulsed: Bool, reduceMotion: Bool) -> Double {
        guard isActive, allowsHintPulse(reduceMotion: reduceMotion) else { return 1 }
        return pulsed ? 1 : hintPulseMinOpacity
    }

    static func allowsBoardPunch(reduceMotion: Bool) -> Bool {
        !reduceMotion
    }

    static func boardScale(punching: Bool, combo: Int = 1, reduceMotion: Bool) -> CGFloat {
        guard punching, allowsBoardPunch(reduceMotion: reduceMotion) else { return 1 }
        return boardPunchScale(combo: combo)
    }

    static func boardPunchAnimation(reduceMotion: Bool) -> Animation? {
        guard allowsBoardPunch(reduceMotion: reduceMotion) else { return nil }
        return .spring(response: boardPunchSpringResponse, dampingFraction: boardPunchSpringDamping)
    }

    static let buttonPressedScale: CGFloat = 0.96
    /// Darkens pressed fills without letting the dark backdrop bleed through the gradient.
    static let buttonPressedBrightness: Double = -0.04
    static let buttonPressSpringResponse: Double = 0.22
    static let buttonPressSpringDamping: Double = 0.7
    static let buttonPressReducedDuration: Double = 0.12

    static func allowsButtonPressScale(reduceMotion: Bool) -> Bool {
        !reduceMotion
    }

    static func buttonPressScale(isPressed: Bool, reduceMotion: Bool) -> CGFloat {
        guard isPressed, allowsButtonPressScale(reduceMotion: reduceMotion) else { return 1 }
        return buttonPressedScale
    }

    static func buttonPressBrightness(isPressed: Bool) -> Double {
        isPressed ? buttonPressedBrightness : 0
    }

    /// Press is immediate. Release uses the shared spring, unless Reduce Motion keeps a short fade.
    static func buttonPressAnimation(isPressed: Bool, reduceMotion: Bool) -> Animation? {
        if reduceMotion {
            return .easeInOut(duration: buttonPressReducedDuration)
        }
        guard !isPressed else { return nil }
        return .spring(response: buttonPressSpringResponse, dampingFraction: buttonPressSpringDamping)
    }

    static let invalidSwapShakeAmplitude: CGFloat = 3
    static let invalidSwapShakeOscillations: Double = 3
    static let invalidSwapShakeDuration: TimeInterval = 0.30
    /// Covers the 0.32 s return spring plus a short read after shake and return finish.
    static let invalidSwapRejectDuration: TimeInterval = 0.62
    static var invalidSwapRejectMilliseconds: Int {
        Int((invalidSwapRejectDuration * 1_000).rounded())
    }

    static func allowsInvalidSwapShake(reduceMotion: Bool) -> Bool {
        !reduceMotion
    }

    static func invalidSwapShakeAnimation(reduceMotion: Bool) -> Animation? {
        guard allowsInvalidSwapShake(reduceMotion: reduceMotion) else { return nil }
        return .linear(duration: invalidSwapShakeDuration)
    }

    static func invalidSwapShakeOffset(
        progress: CGFloat,
        isRejected: Bool,
        reduceMotion: Bool
    ) -> CGFloat {
        guard isRejected, allowsInvalidSwapShake(reduceMotion: reduceMotion) else { return 0 }
        let clamped = min(max(progress, 0), 1)
        let angle = Double(clamped) * invalidSwapShakeOscillations * 2 * Double.pi
        return CGFloat(sin(angle)) * invalidSwapShakeAmplitude
    }

    /// Reduce Motion keeps a static rim on the two gems for the reject window.
    static func showsInvalidSwapHighlight(isRejected: Bool, reduceMotion: Bool) -> Bool {
        isRejected && reduceMotion
    }

    // MARK: - Gem drag

    static let dragAxisLockDistance: CGFloat = 8
    static let dragInvalidMaxCells: CGFloat = 0.18
    static let dragCancelThresholdFactor: CGFloat = 0.5
    static let dragReturnSpringResponse: Double = 0.22
    static let dragReturnSpringDamping: Double = 0.86
    /// Matches the existing board swap spring so a committed drag finishes as one motion.
    static let dragCommitSpringResponse: Double = 0.32
    static let dragCommitSpringDamping: Double = 0.78

    static func swipeThreshold(cell: CGFloat) -> CGFloat {
        max(18, cell * 0.28)
    }

    static func allowsDragFollow(reduceMotion: Bool) -> Bool {
        !reduceMotion
    }

    static func dragReturnAnimation(reduceMotion: Bool) -> Animation? {
        guard allowsDragFollow(reduceMotion: reduceMotion) else { return nil }
        return .spring(response: dragReturnSpringResponse, dampingFraction: dragReturnSpringDamping)
    }

    static func dragCommitAnimation(reduceMotion: Bool) -> Animation? {
        guard allowsDragFollow(reduceMotion: reduceMotion) else { return nil }
        return .spring(response: dragCommitSpringResponse, dampingFraction: dragCommitSpringDamping)
    }

    static func dragDistance(_ translation: CGSize) -> CGFloat {
        hypot(translation.width, translation.height)
    }

    static func dominantDragAxis(for translation: CGSize) -> BoardDragAxis {
        abs(translation.width) >= abs(translation.height) ? .horizontal : .vertical
    }

    /// Locks after `dragAxisLockDistance`. A later direction change cannot switch axis.
    static func resolvedDragAxis(
        translation: CGSize,
        lockedAxis: BoardDragAxis?
    ) -> BoardDragAxis? {
        if let lockedAxis { return lockedAxis }
        guard dragDistance(translation) >= dragAxisLockDistance else { return nil }
        return dominantDragAxis(for: translation)
    }

    /// Axis used for live follow: locked axis if present, otherwise the current dominant axis.
    static func activeDragAxis(
        translation: CGSize,
        lockedAxis: BoardDragAxis?
    ) -> BoardDragAxis {
        lockedAxis ?? dominantDragAxis(for: translation)
    }

    static func dragAxisTranslation(_ translation: CGSize, axis: BoardDragAxis) -> CGFloat {
        axis == .horizontal ? translation.width : translation.height
    }

    static func dragDirection(axis: BoardDragAxis, axisTranslation: CGFloat) -> SwipeDirection? {
        guard axisTranslation != 0 else { return nil }
        switch axis {
        case .horizontal:
            return axisTranslation > 0 ? .right : .left
        case .vertical:
            return axisTranslation > 0 ? .down : .up
        }
    }

    /// Finger travel as a 0...1 swap preview. Clamped so a full visual swap is one cell step.
    static func dragProgress(axisDistance: CGFloat, step: CGFloat) -> CGFloat {
        guard step > 0 else { return 0 }
        return min(max(axisDistance / step, 0), 1)
    }

    static func dragFollowOffset(
        axisTranslation: CGFloat,
        step: CGFloat,
        reduceMotion: Bool
    ) -> CGFloat {
        guard allowsDragFollow(reduceMotion: reduceMotion) else { return 0 }
        let sign: CGFloat = axisTranslation < 0 ? -1 : 1
        return sign * dragProgress(axisDistance: abs(axisTranslation), step: step) * step
    }

    /// Rubber-band travel toward a blocked edge or obstacle. Neighbor gems stay put.
    static func resistedDragOffset(
        axisTranslation: CGFloat,
        cell: CGFloat,
        reduceMotion: Bool
    ) -> CGFloat {
        guard allowsDragFollow(reduceMotion: reduceMotion) else { return 0 }
        let limit = dragInvalidMaxCells * cell
        guard limit > 0 else { return 0 }
        let distance = abs(axisTranslation)
        let resisted = limit * distance / (distance + limit)
        return axisTranslation < 0 ? -resisted : resisted
    }

    static func dragOffset(
        axis: BoardDragAxis,
        signedOffset: CGFloat,
        reduceMotion: Bool
    ) -> CGSize {
        guard allowsDragFollow(reduceMotion: reduceMotion) else { return .zero }
        switch axis {
        case .horizontal:
            return CGSize(width: signedOffset, height: 0)
        case .vertical:
            return CGSize(width: 0, height: signedOffset)
        }
    }

    /// Commit only past the current swipe threshold. Cancel if the finger already crossed
    /// the threshold and then came back under half of it. Otherwise a short drag is a tap.
    static func dragReleaseDecision(
        axisDistance: CGFloat,
        peakDistance: CGFloat,
        threshold: CGFloat,
        directionIsValid: Bool
    ) -> BoardDragRelease {
        if !directionIsValid {
            return peakDistance >= threshold ? .cancel : .tap
        }
        if axisDistance >= threshold {
            return .commit
        }
        if peakDistance >= threshold, axisDistance < threshold * dragCancelThresholdFactor {
            return .cancel
        }
        return .tap
    }

    // MARK: - Cascade refill

    /// Short drop used when a refill segment sits under a stone and cannot enter from the top edge.
    static let spawnFallUnderStoneCells = 1

    /// Top segments drop as a compact stack of `newGemCount` cells. Segments under a stone drop one cell.
    static func spawnFallCells(segmentStartRow: Int, newGemCount: Int) -> Int {
        guard newGemCount > 0 else { return 0 }
        if segmentStartRow == 0 {
            return newGemCount
        }
        return spawnFallUnderStoneCells
    }

    static func spawnFadesIn(segmentStartRow: Int) -> Bool {
        segmentStartRow != 0
    }

    static func allowsSpawnFall(reduceMotion: Bool) -> Bool {
        !reduceMotion
    }

    static func spawnFallOffset(cells: Int, step: CGFloat, reduceMotion: Bool) -> CGFloat {
        guard allowsSpawnFall(reduceMotion: reduceMotion) else { return 0 }
        return -CGFloat(max(cells, 0)) * step
    }

    /// Cascade insertions fall, unless Reduce Motion keeps a fade. Other insertions stay at identity here
    /// so the board can keep today's default appearance for loads and reshuffles.
    static func spawnInsertion(
        isCascadeSpawn: Bool,
        fallCells: Int,
        fadesIn: Bool,
        reduceMotion: Bool
    ) -> SpawnInsertion {
        guard isCascadeSpawn else { return .identity }
        guard allowsSpawnFall(reduceMotion: reduceMotion), fallCells > 0 else { return .fade }
        return .fall(cells: fallCells, fadesIn: fadesIn)
    }

    // MARK: - Cascade pauses

    static let cascadeClearingBaseMilliseconds = 280
    static let cascadeClearingMinMilliseconds = 190
    static let cascadeFallBaseMilliseconds = 175
    static let cascadeFallPerCellMilliseconds = 45
    static let cascadeFallMinMilliseconds = 220
    static let cascadeFallMaxMilliseconds = 420
    static let cascadeComboDecay = 0.88
    static let cascadeComboFloor = 0.70
    static let cascadeReduceMotionFactor = 0.6
    static let cascadeClearingReduceMotionMinMilliseconds = 120
    static let cascadeFallReduceMotionMinMilliseconds = 140

    /// Combo 1 keeps full pauses. Later combos decay by 0.88, then hold at 0.70 from combo 4.
    static func cascadeComboFactor(combo: Int) -> Double {
        let step = max(combo, 1) - 1
        return max(cascadeComboFloor, pow(cascadeComboDecay, Double(step)))
    }

    static func cascadeClearingPauseMilliseconds(combo: Int, reduceMotion: Bool) -> Int {
        let scaled = Int((Double(cascadeClearingBaseMilliseconds) * cascadeComboFactor(combo: combo)).rounded())
        let pause = max(cascadeClearingMinMilliseconds, scaled)
        return cascadePauseMilliseconds(
            pause,
            reduceMotion: reduceMotion,
            reduceMotionMinimum: cascadeClearingReduceMotionMinMilliseconds
        )
    }

    /// Fall wait follows the longest drop in the cascade, then shortens with the combo.
    static func cascadeFallPauseMilliseconds(distance: Int, combo: Int, reduceMotion: Bool) -> Int {
        let cells = max(distance, 0)
        let raw = cascadeFallBaseMilliseconds + cascadeFallPerCellMilliseconds * cells
        let clamped = min(max(raw, cascadeFallMinMilliseconds), cascadeFallMaxMilliseconds)
        let scaled = Int((Double(clamped) * cascadeComboFactor(combo: combo)).rounded())
        return cascadePauseMilliseconds(
            scaled,
            reduceMotion: reduceMotion,
            reduceMotionMinimum: cascadeFallReduceMotionMinMilliseconds
        )
    }

    static func cascadePauseMilliseconds(
        _ milliseconds: Int,
        reduceMotion: Bool,
        reduceMotionMinimum: Int
    ) -> Int {
        guard reduceMotion else { return milliseconds }
        let reduced = Int((Double(milliseconds) * cascadeReduceMotionFactor).rounded())
        return max(reduceMotionMinimum, reduced)
    }

    // MARK: - Special birth

    static let specialBirthPopScale: CGFloat = 1.25
    static let specialBirthPopRiseDuration: TimeInterval = 0.10
    static let specialBirthPopSpringResponse: Double = 0.28
    static let specialBirthPopSpringDamping: Double = 0.58
    static let specialBirthRingDuration: TimeInterval = 0.38
    static let specialBirthRingStartScale: CGFloat = 0.62
    static let specialBirthRingEndScale: CGFloat = 1.92
    static let specialBirthFlashPeakOpacity: Double = 0.72
    static let specialBirthFlashDuration: TimeInterval = 0.14
    /// Full birth window stays under 450 ms so it can play inside the clearing pause.
    static let specialBirthDuration: TimeInterval = 0.42
    static let specialBirthReduceMotionDuration: TimeInterval = 0.30
    static let specialBirthZIndex: Double = 5

    static func allowsSpecialBirthPop(reduceMotion: Bool) -> Bool {
        !reduceMotion
    }

    static func allowsSpecialBirthRingExpansion(reduceMotion: Bool) -> Bool {
        !reduceMotion
    }

    static func allowsSpecialBirthFlash(reduceMotion: Bool) -> Bool {
        !reduceMotion
    }

    static func showsSpecialBirthStaticHighlight(reduceMotion: Bool) -> Bool {
        reduceMotion
    }

    static func specialBirthEffectDuration(reduceMotion: Bool) -> TimeInterval {
        reduceMotion ? specialBirthReduceMotionDuration : specialBirthDuration
    }

    static func specialBirthPopRiseAnimation(reduceMotion: Bool) -> Animation? {
        guard allowsSpecialBirthPop(reduceMotion: reduceMotion) else { return nil }
        return .easeOut(duration: specialBirthPopRiseDuration)
    }

    static func specialBirthPopSettleAnimation(reduceMotion: Bool) -> Animation? {
        guard allowsSpecialBirthPop(reduceMotion: reduceMotion) else { return nil }
        return .spring(
            response: specialBirthPopSpringResponse,
            dampingFraction: specialBirthPopSpringDamping
        )
    }

    static func specialBirthRingAnimation(reduceMotion: Bool) -> Animation? {
        guard allowsSpecialBirthRingExpansion(reduceMotion: reduceMotion) else { return nil }
        return .easeOut(duration: specialBirthRingDuration)
    }

    static func specialBirthFlashAnimation(reduceMotion: Bool) -> Animation? {
        guard allowsSpecialBirthFlash(reduceMotion: reduceMotion) else { return nil }
        return .easeOut(duration: specialBirthFlashDuration)
    }

    static func specialBirthPopScale(isRising: Bool, reduceMotion: Bool) -> CGFloat {
        guard isRising, allowsSpecialBirthPop(reduceMotion: reduceMotion) else { return 1 }
        return specialBirthPopScale
    }

    // MARK: - Special activation

    /// Beam and bomb ring play inside the clearing pause and the start of the fall.
    static let specialActivationDuration: TimeInterval = 0.38
    static let specialActivationReduceMotionDuration: TimeInterval = 0.30
    /// Stripe beam height or width, as a fraction of one cell.
    static let specialActivationBeamThickness: CGFloat = 0.5
    static let specialActivationBeamThinScale: CGFloat = 0.14
    static let specialActivationBombRingStartScale: CGFloat = 0.18
    static let specialActivationBombFlashPeakOpacity: Double = 0.48
    static let specialActivationBombFlashDuration: TimeInterval = 0.12
    static let specialActivationBaseOpacity: Double = 0.78
    static let specialActivationMinOpacity: Double = 0.32
    static let specialActivationReduceMotionOpacity: Double = 0.40
    /// Above resting gems, under a newborn special and match particles.
    static let specialActivationZIndex: Double = 4.5

    static func specialActivationEffectDuration(reduceMotion: Bool) -> TimeInterval {
        reduceMotion ? specialActivationReduceMotionDuration : specialActivationDuration
    }

    static func allowsSpecialActivationBeamMotion(reduceMotion: Bool) -> Bool {
        !reduceMotion
    }

    static func allowsSpecialActivationRingExpansion(reduceMotion: Bool) -> Bool {
        !reduceMotion
    }

    static func showsSpecialActivationStaticHighlight(reduceMotion: Bool) -> Bool {
        reduceMotion
    }

    /// Many simultaneous activations share the board; each effect is dimmer so gems stay readable.
    static func specialActivationOpacity(eventCount: Int, reduceMotion: Bool) -> Double {
        let count = Double(max(eventCount, 1))
        let base = reduceMotion ? specialActivationReduceMotionOpacity : specialActivationBaseOpacity
        return max(specialActivationMinOpacity, base / sqrt(count))
    }

    static func specialActivationAnimation(reduceMotion: Bool) -> Animation? {
        guard allowsSpecialActivationBeamMotion(reduceMotion: reduceMotion) else { return nil }
        return .easeIn(duration: specialActivationDuration)
    }

    static func specialActivationBombFlashAnimation(reduceMotion: Bool) -> Animation? {
        guard allowsSpecialActivationRingExpansion(reduceMotion: reduceMotion) else { return nil }
        return .easeOut(duration: specialActivationBombFlashDuration)
    }

    // MARK: - Obstacle hits

    /// Cell overlays play inside the clearing pause and the start of the fall.
    static let obstacleHitDuration: TimeInterval = 0.38
    static let obstacleHitReduceMotionDuration: TimeInterval = 0.30
    static let obstacleHitBaseOpacity: Double = 0.72
    static let obstacleHitMinOpacity: Double = 0.30
    static let obstacleHitReduceMotionOpacity: Double = 0.42
    static let obstacleHitChainTrembleAmplitude: CGFloat = 2.2
    static let obstacleHitStoneShakeAmplitude: CGFloat = 2.4
    static let obstacleHitStoneDestroyShakeAmplitude: CGFloat = 4.0
    static let obstacleHitShakeOscillations: Double = 3
    static let obstacleHitFragmentTravel: CGFloat = 0.42
    /// Above resting gems, under special beams, newborn specials, and match particles.
    static let obstacleHitZIndex: Double = 4.2

    static func obstacleHitEffectDuration(reduceMotion: Bool) -> TimeInterval {
        reduceMotion ? obstacleHitReduceMotionDuration : obstacleHitDuration
    }

    static func allowsObstacleHitShake(reduceMotion: Bool) -> Bool {
        !reduceMotion
    }

    static func allowsObstacleHitFragments(reduceMotion: Bool) -> Bool {
        !reduceMotion
    }

    static func allowsObstacleHitTremble(reduceMotion: Bool) -> Bool {
        !reduceMotion
    }

    static func showsObstacleHitStaticHighlight(reduceMotion: Bool) -> Bool {
        reduceMotion
    }

    /// Many simultaneous hits share the board; each effect is dimmer so gems stay readable.
    static func obstacleHitOpacity(eventCount: Int, reduceMotion: Bool) -> Double {
        let count = Double(max(eventCount, 1))
        let base = reduceMotion ? obstacleHitReduceMotionOpacity : obstacleHitBaseOpacity
        return max(obstacleHitMinOpacity, base / sqrt(count))
    }

    static func obstacleHitShakeAmplitude(
        kind: ObstacleHitKind,
        outcome: ObstacleHitOutcome,
        reduceMotion: Bool
    ) -> CGFloat {
        guard allowsObstacleHitShake(reduceMotion: reduceMotion) else { return 0 }
        switch (kind, outcome) {
        case (.stone, .destroyed):
            return obstacleHitStoneDestroyShakeAmplitude
        case (.stone, _):
            return obstacleHitStoneShakeAmplitude
        case (.chain, _):
            return obstacleHitChainTrembleAmplitude
        case (.ice, _):
            return 0
        }
    }

    static func obstacleHitShakeOffset(
        progress: CGFloat,
        kind: ObstacleHitKind,
        outcome: ObstacleHitOutcome,
        reduceMotion: Bool
    ) -> CGFloat {
        let amplitude = obstacleHitShakeAmplitude(kind: kind, outcome: outcome, reduceMotion: reduceMotion)
        guard amplitude > 0 else { return 0 }
        let clamped = min(max(progress, 0), 1)
        let angle = Double(clamped) * obstacleHitShakeOscillations * 2 * Double.pi
        return CGFloat(sin(angle)) * amplitude * (1 - clamped)
    }

    static func obstacleHitAnimation(reduceMotion: Bool) -> Animation? {
        guard !showsObstacleHitStaticHighlight(reduceMotion: reduceMotion) else { return nil }
        return .easeOut(duration: obstacleHitDuration)
    }

    // MARK: - Cascade combo feedback

    /// Combo 1 keeps the existing punch. Later combos deepen toward the floor at combo 5.
    static let boardPunchComboFloor: CGFloat = 0.955
    static let boardPunchComboCap = 5

    static let comboBadgeMinCombo = 2
    static let comboBadgeScaleCapCombo = 5
    static let comboBadgeScaleStep: CGFloat = 0.12
    static let comboBadgeReduceMotionScale: CGFloat = 1
    static let comboBadgeDuration: TimeInterval = 0.65
    static let comboBadgePopStartScale: CGFloat = 0.62
    static let comboBadgePopSpringResponse: Double = 0.28
    static let comboBadgePopSpringDamping: Double = 0.52
    static let comboBadgeRise: CGFloat = 8
    static let comboBadgeExitDuration: TimeInterval = 0.18
    static let comboBadgeFadeDuration: TimeInterval = 0.16
    /// Above match particles so the top-of-board badge stays readable.
    static let comboBadgeZIndex: Double = 7

    static let comboPointsComboOneScale: CGFloat = 0.86
    static let comboPointsComboOneOpacity: Double = 0.72
    static let comboPointsRise: CGFloat = 14
    static let comboPointsComboOneFontSize: CGFloat = 13
    static let comboPointsFontSize: CGFloat = 16
    static let comboBadgeFontSize: CGFloat = 15

    /// Yellow at combo 2, warming through orange to red at combo 5 and above.
    static let comboBadgeTintCombo2 = ComboBadgeTint(red: 1.00, green: 0.84, blue: 0.22)
    static let comboBadgeTintCombo3 = ComboBadgeTint(red: 1.00, green: 0.66, blue: 0.16)
    static let comboBadgeTintCombo4 = ComboBadgeTint(red: 1.00, green: 0.46, blue: 0.12)
    static let comboBadgeTintCombo5 = ComboBadgeTint(red: 0.94, green: 0.24, blue: 0.16)

    static func showsComboBadge(combo: Int) -> Bool {
        combo >= comboBadgeMinCombo
    }

    static func boardPunchScale(combo: Int) -> CGFloat {
        let capped = min(max(combo, 1), boardPunchComboCap)
        guard capped > 1 else { return boardPunchScale }
        let progress = CGFloat(capped - 1) / CGFloat(boardPunchComboCap - 1)
        return boardPunchScale + (boardPunchComboFloor - boardPunchScale) * progress
    }

    static func comboBadgeScale(combo: Int, reduceMotion: Bool) -> CGFloat {
        guard !reduceMotion else { return comboBadgeReduceMotionScale }
        switch min(max(combo, comboBadgeMinCombo), comboBadgeScaleCapCombo) {
        case 3:
            return 1.12
        case 4:
            return 1.24
        case 5:
            return 1.36
        default:
            return 1.00
        }
    }

    static func comboBadgeTint(combo: Int) -> ComboBadgeTint {
        switch min(max(combo, comboBadgeMinCombo), comboBadgeScaleCapCombo) {
        case 3:
            return comboBadgeTintCombo3
        case 4:
            return comboBadgeTintCombo4
        case 5:
            return comboBadgeTintCombo5
        default:
            return comboBadgeTintCombo2
        }
    }

    static func comboBadgeColor(combo: Int) -> Color {
        comboBadgeTint(combo: combo).color
    }

    static func comboPointsScale(combo: Int, reduceMotion: Bool) -> CGFloat {
        guard !reduceMotion else { return 1 }
        return combo <= 1 ? comboPointsComboOneScale : 1
    }

    static func comboPointsOpacity(combo: Int) -> Double {
        combo <= 1 ? comboPointsComboOneOpacity : 1
    }

    static func comboPointsFontSize(combo: Int, reduceMotion: Bool) -> CGFloat {
        if reduceMotion || combo > 1 {
            return comboPointsFontSize
        }
        return comboPointsComboOneFontSize
    }

    static func allowsComboBadgePop(reduceMotion: Bool) -> Bool {
        !reduceMotion
    }

    static func allowsComboBadgeRise(reduceMotion: Bool) -> Bool {
        !reduceMotion
    }

    static func allowsComboPointsRise(reduceMotion: Bool) -> Bool {
        !reduceMotion
    }

    static func comboBadgeHoldDuration(reduceMotion: Bool) -> TimeInterval {
        let exit = reduceMotion ? comboBadgeFadeDuration : comboBadgeExitDuration
        return max(0, comboBadgeDuration - exit)
    }

    static func comboBadgePopAnimation(reduceMotion: Bool) -> Animation? {
        guard allowsComboBadgePop(reduceMotion: reduceMotion) else { return nil }
        return .spring(
            response: comboBadgePopSpringResponse,
            dampingFraction: comboBadgePopSpringDamping
        )
    }

    static func comboBadgeFadeAnimation(reduceMotion: Bool) -> Animation {
        .easeInOut(duration: reduceMotion ? comboBadgeFadeDuration : comboBadgeExitDuration)
    }

    static func comboBadgeExitOffset(reduceMotion: Bool) -> CGFloat {
        allowsComboBadgeRise(reduceMotion: reduceMotion) ? -comboBadgeRise : 0
    }

    static func comboPointsExitOffset(reduceMotion: Bool) -> CGFloat {
        allowsComboPointsRise(reduceMotion: reduceMotion) ? -comboPointsRise : 0
    }

    // MARK: - Level entrance

    static let levelEntranceColumnDelayMilliseconds = 55
    static let levelEntranceAbbreviatedColumnDelayMilliseconds = 35
    /// Fall window after a column starts, sized so eight columns finish in about 1_035 ms.
    static let levelEntranceFallMilliseconds = 650
    static let levelEntranceAbbreviatedFallMilliseconds = 450
    static let levelEntranceReduceMotionMilliseconds = 200
    static let levelEntranceStoneFadeMilliseconds = 180
    static let levelEntranceStoneStartScale: CGFloat = 0.86
    /// Covers the slowed full deal so the objective stays readable until the grid lands.
    static let objectiveBannerMilliseconds = 1_200
    static let objectiveBannerFadeMilliseconds = 160

    static func showsObjectiveBanner(kind: BoardEntranceKind) -> Bool {
        kind == .full
    }

    static func allowsLevelEntranceFall(reduceMotion: Bool) -> Bool {
        !reduceMotion
    }

    static func levelEntranceColumnDelayMilliseconds(kind: BoardEntranceKind, reduceMotion: Bool) -> Int {
        guard allowsLevelEntranceFall(reduceMotion: reduceMotion) else { return 0 }
        switch kind {
        case .none:
            return 0
        case .full:
            return levelEntranceColumnDelayMilliseconds
        case .abbreviated:
            return levelEntranceAbbreviatedColumnDelayMilliseconds
        }
    }

    static func levelEntranceFallMilliseconds(kind: BoardEntranceKind, reduceMotion: Bool) -> Int {
        if reduceMotion { return levelEntranceReduceMotionMilliseconds }
        switch kind {
        case .none:
            return 0
        case .full:
            return levelEntranceFallMilliseconds
        case .abbreviated:
            return levelEntranceAbbreviatedFallMilliseconds
        }
    }

    /// Last column delay plus the fall: about 1_035 ms full, about 695 ms abbreviated.
    static func levelEntranceDurationMilliseconds(
        columns: Int,
        kind: BoardEntranceKind,
        reduceMotion: Bool
    ) -> Int {
        guard kind != .none else { return 0 }
        if reduceMotion { return levelEntranceReduceMotionMilliseconds }
        let lastColumn = max(columns - 1, 0)
        return lastColumn * levelEntranceColumnDelayMilliseconds(kind: kind, reduceMotion: false)
            + levelEntranceFallMilliseconds(kind: kind, reduceMotion: false)
    }

    /// Falls may start only after the board has a real cell step, otherwise the first
    /// columns would render already in place with a zero offset.
    static func canStartLevelEntranceFalls(step: CGFloat) -> Bool {
        step > 0
    }

    /// A new entrance token starts with every column unsettled, even if the previous
    /// deal left those columns marked settled on the same board view.
    static func isLevelEntranceColumnSettled(
        isEntering: Bool,
        column: Int,
        sessionToken: Int,
        entranceToken: Int,
        settledColumns: Set<Int>
    ) -> Bool {
        guard isEntering else { return true }
        guard sessionToken == entranceToken else { return false }
        return settledColumns.contains(column)
    }

    /// Input stays locked until the dealt grid is readable, then unlocks immediately.
    static func levelEntranceInputUnlockMilliseconds(
        columns: Int,
        kind: BoardEntranceKind,
        reduceMotion: Bool
    ) -> Int {
        levelEntranceDurationMilliseconds(columns: columns, kind: kind, reduceMotion: reduceMotion)
    }

    static func levelEntranceAnimation(
        kind: BoardEntranceKind,
        reduceMotion: Bool
    ) -> Animation {
        let duration = Double(levelEntranceFallMilliseconds(kind: kind, reduceMotion: reduceMotion)) / 1_000
        if reduceMotion {
            return .easeInOut(duration: duration)
        }
        return .spring(duration: duration, bounce: kind == .abbreviated ? 0.12 : 0.18)
    }

    static func levelEntranceStoneAnimation(reduceMotion: Bool) -> Animation {
        let duration = Double(
            reduceMotion ? levelEntranceReduceMotionMilliseconds : levelEntranceStoneFadeMilliseconds
        ) / 1_000
        return .easeOut(duration: duration)
    }

    static func levelEntranceStoneScale(visible: Bool, reduceMotion: Bool) -> CGFloat {
        if reduceMotion || visible { return 1 }
        return levelEntranceStoneStartScale
    }

    /// First row of the contiguous gem run that contains `row`, stopping at stones.
    static func levelEntranceSegmentStartRow(row: Int, stoneRows: Set<Int>) -> Int {
        var start = row
        while start > 0, !stoneRows.contains(start - 1) {
            start -= 1
        }
        return start
    }

    static func levelEntranceSegmentGemCount(startRow: Int, rows: Int, stoneRows: Set<Int>) -> Int {
        var count = 0
        var current = startRow
        while current < rows, !stoneRows.contains(current) {
            count += 1
            current += 1
        }
        return count
    }

    static func levelEntranceFallCells(
        row: Int,
        rows: Int,
        stoneRows: Set<Int>,
        reduceMotion: Bool
    ) -> Int {
        guard allowsLevelEntranceFall(reduceMotion: reduceMotion) else { return 0 }
        let start = levelEntranceSegmentStartRow(row: row, stoneRows: stoneRows)
        let count = levelEntranceSegmentGemCount(startRow: start, rows: rows, stoneRows: stoneRows)
        return spawnFallCells(segmentStartRow: start, newGemCount: count)
    }

    static func levelEntranceFadesIn(row: Int, stoneRows: Set<Int>, reduceMotion: Bool) -> Bool {
        if reduceMotion { return true }
        let start = levelEntranceSegmentStartRow(row: row, stoneRows: stoneRows)
        return spawnFadesIn(segmentStartRow: start)
    }

    static func objectiveBannerAnimation() -> Animation {
        .easeInOut(duration: Double(objectiveBannerFadeMilliseconds) / 1_000)
    }

    // MARK: - Victory sequence

    static let victoryBoardGlowMilliseconds = 350
    static let victoryBoardGlowBrightness: Double = 0.10
    static let victoryStarIntervalMilliseconds = 280
    static let victoryStarSettleMilliseconds = 280
    static let victoryStarBounceMilliseconds = 220
    static let victoryStarPopScale: CGFloat = 1.28
    static let victoryStarPopSpringResponse: Double = 0.32
    static let victoryStarPopSpringDamping: Double = 0.52
    static let victoryScoreCountMilliseconds = 900
    /// Beat after the stars and score so the reward can be read before title and buttons.
    static let victoryChromeHoldMilliseconds = 350
    static let victoryChromeFadeMilliseconds = 200
    static let victoryChromePopScale: CGFloat = 0.96
    static let victoryReduceMotionFadeMilliseconds = 200

    static func allowsVictoryStarPop(reduceMotion: Bool) -> Bool {
        !reduceMotion
    }

    static func allowsVictoryChromePop(reduceMotion: Bool) -> Bool {
        !reduceMotion
    }

    static func victoryBoardGlowBrightness(active: Bool, reduceMotion: Bool) -> Double {
        guard active else { return 0 }
        return reduceMotion ? victoryBoardGlowBrightness * 0.6 : victoryBoardGlowBrightness
    }

    static func victoryStarScale(filled: Bool, bouncing: Bool, reduceMotion: Bool) -> CGFloat {
        guard filled else { return reduceMotion ? 1 : 0.35 }
        if bouncing, allowsVictoryStarPop(reduceMotion: reduceMotion) {
            return victoryStarPopScale
        }
        return 1
    }

    static func victoryStarAnimation(reduceMotion: Bool) -> Animation {
        if reduceMotion {
            return .easeInOut(duration: Double(victoryReduceMotionFadeMilliseconds) / 1_000)
        }
        return .spring(response: victoryStarPopSpringResponse, dampingFraction: victoryStarPopSpringDamping)
    }

    static func victoryChromeAnimation(reduceMotion: Bool) -> Animation {
        if reduceMotion {
            return .easeInOut(duration: Double(victoryReduceMotionFadeMilliseconds) / 1_000)
        }
        return .easeOut(duration: Double(victoryChromeFadeMilliseconds) / 1_000)
    }

    static func victoryChromeScale(visible: Bool, reduceMotion: Bool) -> CGFloat {
        if reduceMotion || visible { return 1 }
        return victoryChromePopScale
    }

    /// Glow, then stars and the score count in parallel, a short hold, then title and buttons.
    static func victorySequenceDurationMilliseconds(earnedStars: Int, reduceMotion: Bool) -> Int {
        if reduceMotion {
            return victoryReduceMotionFadeMilliseconds * 3
        }
        let stars = max(earnedStars, 0)
        let starSpan = stars == 0
            ? 0
            : (stars - 1) * victoryStarIntervalMilliseconds + victoryStarSettleMilliseconds
        let reward = max(starSpan, victoryScoreCountMilliseconds)
        return victoryBoardGlowMilliseconds
            + reward
            + victoryChromeHoldMilliseconds
            + victoryChromeFadeMilliseconds
    }

    static func victoryDisplayedScore(elapsedMilliseconds: Int, total: Int, reduceMotion: Bool) -> Int {
        let clampedTotal = max(total, 0)
        if reduceMotion { return clampedTotal }
        let duration = max(victoryScoreCountMilliseconds, 1)
        let progress = min(1, max(0, Double(elapsedMilliseconds) / Double(duration)))
        return Int((Double(clampedTotal) * progress).rounded())
    }

    // MARK: - Defeat sequence

    static let defeatBoardFadeMilliseconds = 500
    static let defeatBoardSaturation: Double = 0.28
    static let defeatBoardBrightness: Double = -0.08
    static let defeatOverlayDelayMilliseconds = 180
    static let defeatButtonsDelayMilliseconds = 520
    static let defeatFadeMilliseconds = 200

    static func allowsDefeatDesaturation(reduceMotion: Bool) -> Bool {
        !reduceMotion
    }

    static func defeatBoardSaturation(active: Bool, reduceMotion: Bool) -> Double {
        guard active, allowsDefeatDesaturation(reduceMotion: reduceMotion) else { return 1 }
        return defeatBoardSaturation
    }

    static func defeatBoardBrightness(active: Bool, reduceMotion: Bool) -> Double {
        guard active, allowsDefeatDesaturation(reduceMotion: reduceMotion) else { return 0 }
        return defeatBoardBrightness
    }

    static func defeatFadeAnimation(reduceMotion: Bool) -> Animation {
        .easeInOut(duration: Double(reduceMotion ? defeatFadeMilliseconds : defeatBoardFadeMilliseconds) / 1_000)
    }

    static func defeatSequenceDurationMilliseconds(reduceMotion: Bool) -> Int {
        if reduceMotion { return defeatFadeMilliseconds * 2 }
        return defeatButtonsDelayMilliseconds + defeatFadeMilliseconds
    }

    // MARK: - Screen navigation

    static let screenTransitionMilliseconds = 320
    static let screenTransitionReduceMotionMilliseconds = 200
    /// Under-page travel as a fraction of container width, matching a light iOS-style parallax.
    static let screenTransitionParallaxFraction: CGFloat = 0.30
    static let screenTransitionEdgeShadowOpacity: Double = 0.38
    static let screenTransitionEdgeShadowRadius: CGFloat = 14
    static let screenTransitionEdgeShadowOffsetX: CGFloat = -8

    static func screenTransitionDurationMilliseconds(reduceMotion: Bool) -> Int {
        reduceMotion ? screenTransitionReduceMotionMilliseconds : screenTransitionMilliseconds
    }

    static func allowsScreenTransitionSlide(reduceMotion: Bool) -> Bool {
        !reduceMotion
    }

    static func screenTransitionAnimation(reduceMotion: Bool) -> Animation {
        let duration = Double(screenTransitionDurationMilliseconds(reduceMotion: reduceMotion)) / 1_000
        if reduceMotion {
            return .easeInOut(duration: duration)
        }
        return .easeOut(duration: duration)
    }

    /// Slide keeps both pages fully opaque. Reduce Motion fades one page at a time onto the backdrop.
    static func screenTransitionOpacity(
        role: ScreenTransitionRole,
        progress: Double,
        reduceMotion: Bool
    ) -> Double {
        guard reduceMotion else { return 1 }
        let clamped = min(1, max(0, progress))
        switch role {
        case .outgoing:
            return clamped < 0.5 ? 1 - clamped * 2 : 0
        case .incoming:
            return clamped < 0.5 ? 0 : (clamped - 0.5) * 2
        }
    }

    /// Forward: incoming page enters from the right; outgoing stays underneath with optional parallax.
    /// Back: outgoing page leaves to the right; incoming waits underneath with optional parallax.
    static func screenTransitionOffsetX(
        role: ScreenTransitionRole,
        direction: ScreenNavigationDirection,
        progress: Double,
        width: CGFloat,
        reduceMotion: Bool
    ) -> CGFloat {
        guard allowsScreenTransitionSlide(reduceMotion: reduceMotion) else { return 0 }
        let clamped = CGFloat(min(1, max(0, progress)))
        let travel = max(width, 0)
        let parallax = travel * screenTransitionParallaxFraction
        switch (direction, role) {
        case (.forward, .incoming):
            return (1 - clamped) * travel
        case (.forward, .outgoing):
            return -clamped * parallax
        case (.back, .outgoing):
            return clamped * travel
        case (.back, .incoming):
            return -(1 - clamped) * parallax
        }
    }

    static func screenTransitionZIndex(
        role: ScreenTransitionRole,
        direction: ScreenNavigationDirection
    ) -> Double {
        switch (direction, role) {
        case (.forward, .incoming), (.back, .outgoing):
            return 1
        case (.forward, .outgoing), (.back, .incoming):
            return 0
        }
    }

    static func showsScreenTransitionEdgeShadow(
        role: ScreenTransitionRole,
        direction: ScreenNavigationDirection,
        reduceMotion: Bool
    ) -> Bool {
        allowsScreenTransitionSlide(reduceMotion: reduceMotion)
            && screenTransitionZIndex(role: role, direction: direction) == 1
    }

    /// True when the two opaque pages together cover `[0, width]` at this progress.
    static func screenTransitionCoversContainer(
        direction: ScreenNavigationDirection,
        progress: Double,
        width: CGFloat,
        reduceMotion: Bool
    ) -> Bool {
        guard width > 0 else { return true }
        if reduceMotion { return true }
        let outgoing = screenTransitionPageRange(
            role: .outgoing,
            direction: direction,
            progress: progress,
            width: width
        )
        let incoming = screenTransitionPageRange(
            role: .incoming,
            direction: direction,
            progress: progress,
            width: width
        )
        return coversSpan(outgoing, incoming, width: width)
    }

    /// Absorb taps only while the page is moving, so the destination never waits past the transition.
    static func screenTransitionBlocksInput(isTransitioning: Bool) -> Bool {
        isTransitioning
    }

    private static func screenTransitionPageRange(
        role: ScreenTransitionRole,
        direction: ScreenNavigationDirection,
        progress: Double,
        width: CGFloat
    ) -> (start: CGFloat, end: CGFloat) {
        let start = screenTransitionOffsetX(
            role: role,
            direction: direction,
            progress: progress,
            width: width,
            reduceMotion: false
        )
        return (start, start + width)
    }

    private static func coversSpan(
        _ first: (start: CGFloat, end: CGFloat),
        _ second: (start: CGFloat, end: CGFloat),
        width: CGFloat
    ) -> Bool {
        let start = min(first.start, second.start)
        let end = max(first.end, second.end)
        let overlap = min(first.end, second.end) - max(first.start, second.start)
        return start <= 0 && end >= width && overlap >= 0
    }
}

struct ComboBadgeTint: Equatable {
    let red: Double
    let green: Double
    let blue: Double

    var color: Color {
        Color(red: red, green: green, blue: blue)
    }
}

enum BoardDragAxis: Equatable {
    case horizontal
    case vertical
}

enum BoardDragRelease: Equatable {
    case tap
    case cancel
    case commit
}

enum SpawnInsertion: Equatable {
    case identity
    case fade
    case fall(cells: Int, fadesIn: Bool)
}

enum ScreenNavigationDirection: Equatable {
    case forward
    case back
}

enum ScreenTransitionRole: Equatable {
    case incoming
    case outgoing
}
