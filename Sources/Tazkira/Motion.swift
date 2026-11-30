import AppKit
import SwiftUI

/// Every Pill animation's timing, in one place.
enum Motion {
    /// For judging the motion by eye: open Tazkira.app --args -slowMotion 5
    static let slowdown = max(1, UserDefaults.standard.double(forKey: "slowMotion"))

    static var reduced: Bool { NSWorkspace.shared.accessibilityDisplayShouldReduceMotion }

    // A little bounce, so the shape overshoots and settles. The words are pinned to the top and don't move with it.
    static var open: Animation {
        (reduced ? Animation.easeInOut(duration: 0.25) : .spring(response: 0.42, dampingFraction: 0.72)).paced
    }

    // The words leave first, then the shape shrinks back into the notch.
    static var close: Animation {
        (reduced ? Animation.easeInOut(duration: 0.25) : .spring(response: 0.45, dampingFraction: 1)).delay(0.08).paced
    }

    static var hover: Animation {
        (reduced ? Animation.easeInOut(duration: 0.2) : .interactiveSpring(response: 0.38, dampingFraction: 0.8)).paced
    }

    /// Real time stretched the same way, for waits that follow an animation.
    static func seconds(_ seconds: Double) -> Duration { .seconds(seconds * slowdown) }
}

extension Animation {
    var paced: Animation { speed(1 / Motion.slowdown) }
}

/// The words arrive soft and a little small, then sharpen once the shape has room for them.
struct Reveal: ViewModifier {
    let shown: Bool
    @Environment(\.accessibilityReduceMotion) private var reduced

    func body(content: Content) -> some View {
        content
            .opacity(shown ? 1 : 0)
            .blur(radius: shown || reduced ? 0 : 8)
            .scaleEffect(shown || reduced ? 1 : 0.94, anchor: .top)
            .animation((shown ? Animation.easeOut(duration: 0.32).delay(0.1) : .easeIn(duration: 0.12)).paced,
                       value: shown)
    }
}

/// One line of the card; each later line arrives a moment after the one above.
struct Arrive: ViewModifier {
    let shown: Bool
    let order: Int
    @Environment(\.accessibilityReduceMotion) private var reduced

    func body(content: Content) -> some View {
        let delay = reduced ? 0 : 0.06 + Double(order) * 0.04
        content
            .opacity(shown ? 1 : 0)
            .offset(y: shown || reduced ? 0 : 6)
            .animation((shown ? Animation.easeOut(duration: 0.3).delay(delay) : .easeIn(duration: 0.1)).paced,
                       value: shown)
    }
}

/// A fade that also softens, for rows that swap places inside the Pill.
private struct Soften: ViewModifier {
    let isSoft: Bool
    @Environment(\.accessibilityReduceMotion) private var reduced

    func body(content: Content) -> some View {
        content.opacity(isSoft ? 0 : 1).blur(radius: isSoft && !reduced ? 6 : 0)
    }
}

extension AnyTransition {
    static var soft: AnyTransition { .modifier(active: Soften(isSoft: true), identity: Soften(isSoft: false)) }
    // Leaves faster than the shape shrinks, so the words are gone before they would be squashed.
    static var softQuickExit: AnyTransition {
        .asymmetric(insertion: .soft, removal: soft.animation(Animation.easeIn(duration: 0.1).paced))
    }
}
