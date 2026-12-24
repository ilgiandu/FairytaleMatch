import SwiftUI

/// Central motion values and Reduce Motion decisions for board selection, idle hint, and match punch.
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
}
