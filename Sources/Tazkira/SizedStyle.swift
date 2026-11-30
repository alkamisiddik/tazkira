import SwiftUI
import TazkiraCore

/// The Pill grows out of the top edge in one of three sizes. Quiet and One line open fully under the mouse.
struct SizedStyle {
    enum Size { case quiet, oneLine, full }
    let size: Size
    var language = Language.english

    var name: String {
        switch size {
        case .quiet: "Quiet"
        case .oneLine: "One line"
        case .full: "Full"
        }
    }

    private let cardWidth: CGFloat = 480
    private let earWidth: CGFloat = 50
    private let lineHeight: CGFloat = 30
    private let widestLine: CGFloat = 640
    private let linePadding: CGFloat = 44

    /// The biggest the Pill gets for this Remembrance, so the window can fit every phase.
    @MainActor
    func largestSize(for remembrance: Remembrance, on screen: ScreenInfo) -> CGSize {
        let card = cardShape(for: remembrance, on: screen)
        return CGSize(width: card.width, height: card.height)
    }

    /// `said` is today's count once the user has tapped the Pill to say they recited it.
    @MainActor
    func pill(for remembrance: Remembrance, on screen: ScreenInfo, phase: PillPhase,
              said: Int?, onClose: @escaping () -> Void) -> AnyView {
        let shape: PillShape = switch (phase, size) {
        case (.closed, _): closedShape(on: screen)
        case (.hovered, _), (.open, .full): cardShape(for: remembrance, on: screen)
        case (.open, _): openShape(for: remembrance, on: screen)
        }
        let outline = NotchOutline(topRadius: shape.topRadius, bottomRadius: shape.bottomRadius)
        let expanded = phase == .hovered || size == .full
        let content = content(for: remembrance, on: screen, expanded: expanded,
                              said: said, isOpen: phase != .closed)
            // Laid out at its final width, so the words never rewrap while the shape grows or shrinks.
            .frame(width: contentWidth(for: remembrance, on: screen, expanded: expanded))
            .overlay(alignment: .topTrailing) {
                CloseButton(action: onClose)
                    .padding(.top, topSpace(on: screen) + 6)
                    .padding(.trailing, 18)
                    .opacity(phase == .hovered && said == nil ? 1 : 0)
                    .allowsHitTesting(phase == .hovered && said == nil)
                    .animation(.easeOut(duration: 0.2).paced, value: phase == .hovered && said == nil)
            }
        return AnyView(TopPill(shape: shape, outline: outline, isOpen: phase != .closed,
                               content: AnyView(content)))
    }

    // Matches the notch so the Pill seems to grow out of it; without one it starts flat against the top edge.
    private func closedShape(on screen: ScreenInfo) -> PillShape {
        screen.hasNotch
            ? PillShape(width: screen.notchWidth, height: screen.notchHeight, bottomRadius: 12, topRadius: 6)
            : PillShape(width: 140, height: 0, bottomRadius: 12, topRadius: 6)
    }

    /// Room at the top of the card, so nothing is drawn under the camera.
    private func topSpace(on screen: ScreenInfo) -> CGFloat { screen.hasNotch ? screen.notchHeight : 4 }

    @MainActor
    private func openShape(for remembrance: Remembrance, on screen: ScreenInfo) -> PillShape {
        switch size {
        case .quiet:
            let width = screen.hasNotch ? screen.notchWidth + earWidth * 2 : 170
            return PillShape(width: width, height: max(lineHeight, screen.notchHeight),
                             bottomRadius: 14, topRadius: 8)
        case .oneLine:
            // Sized to the text, and never narrower than the notch it hangs from.
            let text = fittingWidth(of: line(for: remembrance)) + linePadding
            let width = min(widestLine, max(text, screen.hasNotch ? screen.notchWidth + 60 : 260))
            return PillShape(width: width, height: topSpace(on: screen) * (screen.hasNotch ? 1 : 0) + lineHeight + 2,
                             bottomRadius: 14, topRadius: 8)
        case .full:
            return cardShape(for: remembrance, on: screen)
        }
    }

    @MainActor
    private func cardShape(for remembrance: Remembrance, on screen: ScreenInfo) -> PillShape {
        let width = contentWidth(for: remembrance, on: screen, expanded: true)
        let content = content(for: remembrance, on: screen, expanded: true, said: nil)
        return PillShape(width: width, height: fittingHeight(of: content, width: width),
                         bottomRadius: 32, topRadius: 10)
    }

    // Never narrower than the open row, so hovering only ever grows the Pill.
    @MainActor
    private func contentWidth(for remembrance: Remembrance, on screen: ScreenInfo, expanded: Bool) -> CGFloat {
        if size == .full { return cardWidth }
        let row = openShape(for: remembrance, on: screen).width
        return expanded ? max(cardWidth, row) : row
    }

    // Folded, the top row fills the Pill; opened into the card, the row gives way to the full text.
    @MainActor
    private func content(for remembrance: Remembrance, on screen: ScreenInfo, expanded: Bool,
                         said: Int?, isOpen: Bool = true) -> some View {
        VStack(spacing: 0) {
            switch size {
            case .quiet:
                quietRow(for: remembrance, on: screen, expanded: expanded)
            case .oneLine where !expanded:
                Color.clear.frame(height: screen.hasNotch ? screen.notchHeight : 0)
                line(for: remembrance)
                    .padding(.horizontal, linePadding / 2)
                    .frame(maxWidth: widestLine, minHeight: lineHeight + 2)
                    .transition(.softQuickExit)
            case .oneLine, .full:
                Color.clear.frame(height: topSpace(on: screen))
            }
            if expanded {
                Card(remembrance: remembrance, language: language, said: said, isOpen: isOpen)
                    .transition(.softQuickExit)
            }
        }
        .foregroundStyle(.white)
    }

    private func quietRow(for remembrance: Remembrance, on screen: ScreenInfo, expanded: Bool) -> some View {
        HStack(spacing: 6) {
            Image(systemName: "moon.fill").font(.system(size: 12))
            Spacer(minLength: screen.hasNotch ? screen.notchWidth : 0)
            // The ✕ takes this corner once the card opens, and the card's footer names the kind anyway.
            Text(remembrance.kind.rawValue).font(.system(size: 10, weight: .medium)).lineLimit(1)
                .opacity(expanded ? 0 : 1)
        }
        .foregroundStyle(.white.opacity(0.85))
        .padding(.horizontal, 14)
        .frame(height: max(lineHeight, screen.notchHeight))
    }

    // A long dua would squeeze its sound to a few letters, so then the Arabic shows alone.
    @MainActor
    private func line(for remembrance: Remembrance) -> some View {
        let both = lineRow(for: remembrance, withSound: true)
        let fits = fittingWidth(of: both) + linePadding <= widestLine
        return lineRow(for: remembrance, withSound: fits)
    }

    // Centred, because the middle of a notch is the camera and both sides of it read badly.
    private func lineRow(for remembrance: Remembrance, withSound: Bool) -> some View {
        HStack(spacing: 10) {
            Image(systemName: "moon.fill").font(.system(size: 11))
                .foregroundStyle(.white.opacity(0.7))
            // Amiri sits high in its line box, so its top marks would touch the edge above.
            Text(remembrance.arabic).font(ArabicFont.font(size: 17)).lineLimit(1)
                .environment(\.layoutDirection, .rightToLeft)
                .offset(y: 3)
                .layoutPriority(1)
            if withSound {
                Text("·").foregroundStyle(.white.opacity(0.4))
                Text(remembrance.sound(in: language)).font(.system(size: 12)).lineLimit(1)
                    .foregroundStyle(.white.opacity(0.8))
            }
        }
        .foregroundStyle(.white)
    }
}

/// The full text. Once said, the moon pulses, the Arabic glows and the footer shows today's count.
private struct Card: View {
    let remembrance: Remembrance
    let language: Language
    let said: Int?
    let isOpen: Bool
    // False for the first frame, so a card that slides in on hover still arrives line by line.
    @State private var appeared = false

    var body: some View {
        let shown = appeared && isOpen
        VStack(spacing: 6) {
            Text(remembrance.arabic).font(ArabicFont.font(size: 28)).lineSpacing(8)
                .environment(\.layoutDirection, .rightToLeft)
                .shadow(color: .white.opacity(said == nil ? 0 : 0.6), radius: 10)
                .animation(.easeOut(duration: 0.5).paced, value: said)
                .modifier(Arrive(shown: shown, order: 0))
            Text(remembrance.sound(in: language)).font(.system(size: 14, weight: .medium)).soundStyle(language)
                .foregroundStyle(.white.opacity(0.9))
                .modifier(Arrive(shown: shown, order: 1))
            Text(remembrance.meaning(in: language)).font(.system(size: 13)).lineSpacing(3)
                .foregroundStyle(.white.opacity(0.72))
                .modifier(Arrive(shown: shown, order: 2))
            HStack(spacing: 6) {
                PulsingMoon(trigger: said)
                Text(said.map { "Said it · \($0) today" } ?? remembrance.kindAndSource)
                    .font(.system(size: 11, weight: said == nil ? .regular : .medium))
                    .foregroundStyle(.white.opacity(said == nil ? 0.42 : 0.85))
                    .contentTransition(.opacity)
                    .animation(.easeOut(duration: 0.25).paced, value: said)
            }
            .padding(.top, 2)
            .modifier(Arrive(shown: shown, order: 3))
        }
        .multilineTextAlignment(.center)
        .fixedSize(horizontal: false, vertical: true)
        .padding(EdgeInsets(top: 12, leading: 40, bottom: 22, trailing: 40))
        .frame(maxWidth: .infinity)
        // The whole card is the tap target, gaps between the lines included.
        .contentShape(Rectangle())
        .onAppear { appeared = true }
    }
}

private struct PulsingMoon: View {
    let trigger: Int?

    private struct Pulse {
        var moon = 1.0
        var ring = 1.0
        var ringOpacity = 0.0
    }

    var body: some View {
        Image(systemName: trigger == nil ? "moon.fill" : "checkmark.circle.fill")
            .font(.system(size: 10))
            .foregroundStyle(.white.opacity(trigger == nil ? 0.42 : 0.9))
            .keyframeAnimator(initialValue: Pulse(), trigger: trigger) { moon, pulse in
                moon.scaleEffect(pulse.moon)
                    .background {
                        Circle().stroke(.white, lineWidth: 1)
                            .scaleEffect(pulse.ring)
                            .opacity(pulse.ringOpacity)
                    }
            } keyframes: { _ in
                KeyframeTrack(\.moon) {
                    SpringKeyframe(1.5, duration: 0.18)
                    SpringKeyframe(1, duration: 0.45)
                }
                KeyframeTrack(\.ring) {
                    CubicKeyframe(3.2, duration: 0.8)
                }
                KeyframeTrack(\.ringOpacity) {
                    LinearKeyframe(0.8, duration: 0.05)
                    CubicKeyframe(0, duration: 0.75)
                }
            }
    }
}

private struct CloseButton: View {
    let action: () -> Void
    @State private var isHovered = false

    var body: some View {
        Button(action: action) {
            Image(systemName: "xmark")
                .font(.system(size: 9, weight: .bold))
                .foregroundStyle(.white.opacity(isHovered ? 0.95 : 0.6))
                .frame(width: 20, height: 20)
                .background(Circle().fill(.white.opacity(isHovered ? 0.22 : 0.1)))
        }
        .buttonStyle(.plain)
        .onHover { isHovered = $0 }
        .accessibilityLabel("Close")
    }
}

/// The notch's own outline: top corners that curve out into the menu bar, rounded corners below.
struct NotchOutline: Shape {
    var topRadius: CGFloat
    var bottomRadius: CGFloat

    var animatableData: AnimatablePair<CGFloat, CGFloat> {
        get { AnimatablePair(topRadius, bottomRadius) }
        set { topRadius = newValue.first; bottomRadius = newValue.second }
    }

    func path(in rect: CGRect) -> Path {
        // Shrink the corners on a short or narrow Pill so the curves never cross.
        let top = max(0, min(topRadius, rect.height / 2, rect.width / 4))
        let bottom = max(0, min(bottomRadius, rect.height - top, (rect.width - top * 2) / 2))
        var path = Path()
        path.move(to: CGPoint(x: rect.minX, y: rect.minY))
        path.addQuadCurve(to: CGPoint(x: rect.minX + top, y: rect.minY + top),
                          control: CGPoint(x: rect.minX + top, y: rect.minY))
        path.addLine(to: CGPoint(x: rect.minX + top, y: rect.maxY - bottom))
        path.addQuadCurve(to: CGPoint(x: rect.minX + top + bottom, y: rect.maxY),
                          control: CGPoint(x: rect.minX + top, y: rect.maxY))
        path.addLine(to: CGPoint(x: rect.maxX - top - bottom, y: rect.maxY))
        path.addQuadCurve(to: CGPoint(x: rect.maxX - top, y: rect.maxY - bottom),
                          control: CGPoint(x: rect.maxX - top, y: rect.maxY))
        path.addLine(to: CGPoint(x: rect.maxX - top, y: rect.minY + top))
        path.addQuadCurve(to: CGPoint(x: rect.maxX, y: rect.minY),
                          control: CGPoint(x: rect.maxX - top, y: rect.minY))
        path.closeSubpath()
        return path
    }
}
