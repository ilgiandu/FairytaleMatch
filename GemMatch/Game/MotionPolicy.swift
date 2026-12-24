import SwiftUI

/// Central motion values and Reduce Motion decisions for board selection, idle hint, match punch, button press, and invalid-swap reject.
enum MotionPolicy {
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

    static func boardScale(punching: Bool, reduceMotion: Bool) -> CGFloat {
        guard punching, allowsBoardPunch(reduceMotion: reduceMotion) else { return 1 }
        return boardPunchScale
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
}
