import SwiftUI

/// One calm motion vocabulary for every ReFocus surface.
///
/// Callers should use `animation(_:reduceMotion:)` when motion is optional.
/// Press feedback remains immediate when Reduce Motion is enabled, but it does
/// not scale or interpolate.
enum ReFocusMotion {
    static let pressDuration: Double = 0.10
    static let smallStateDuration: Double = 0.20
    static let navigationDuration: Double = 0.22

    static let press = Animation.easeOut(duration: pressDuration)
    static let smallState = Animation.easeInOut(duration: smallStateDuration)
    static let navigation = Animation.easeOut(duration: navigationDuration)
    static let sheetSpring = Animation.spring(response: 0.34, dampingFraction: 1.0)

    static func animation(
        _ animation: Animation,
        reduceMotion: Bool
    ) -> Animation? {
        reduceMotion ? nil : animation
    }

    static func transition(reduceMotion: Bool) -> AnyTransition {
        reduceMotion
            ? .opacity
            : .opacity.combined(with: .scale(scale: 0.985))
    }
}
