import SwiftUI

/// Shared pressed look for main actions. Uses `configuration.isPressed`, so the
/// control returns to rest if the finger slides off or the gesture cancels.
struct PressedButtonStyle: ButtonStyle {
    @Environment(\.isEnabled) private var isEnabled
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    func makeBody(configuration: Configuration) -> some View {
        let pressed = configuration.isPressed && isEnabled
        configuration.label
            .scaleEffect(MotionPolicy.buttonPressScale(isPressed: pressed, reduceMotion: reduceMotion))
            .brightness(MotionPolicy.buttonPressBrightness(isPressed: pressed))
            .animation(
                MotionPolicy.buttonPressAnimation(isPressed: pressed, reduceMotion: reduceMotion),
                value: pressed
            )
    }
}
