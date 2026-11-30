import AppKit
import SwiftUI
import TazkiraCore

@MainActor
final class PillPresenter {
    private var style: SizedStyle
    private let model: PillModel
    private let panel: NSPanel
    private var clock = PillClock()
    private var hideTask: Task<Void, Never>?
    private var screen: NSScreen?
    private var screenObserver: NSObjectProtocol?

    /// Room around the Pill for its shadow.
    private let margin: CGFloat = 40

    /// Called when the user taps the Pill to say they recited it. Returns today's new count.
    var onSaid: () -> Int = { 0 }

    private var choice: PillStyleChoice
    private var language: Language

    init(choice: PillStyleChoice = .full, in language: Language = .english) {
        self.choice = choice
        self.language = language
        let style = choice.style(in: language)
        self.style = style
        model = PillModel(style: style)
        panel = NSPanel(contentRect: .zero, styleMask: [.borderless, .nonactivatingPanel],
                        backing: .buffered, defer: true)
        panel.isOpaque = false
        panel.backgroundColor = .clear
        panel.hasShadow = false
        panel.level = NSWindow.Level(rawValue: NSWindow.Level.mainMenu.rawValue + 3)
        panel.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .stationary, .ignoresCycle]
        let host = NSHostingView(rootView: PillView(model: model))
        // The panel keeps the size we give it; the Pill animates inside.
        host.sizingOptions = []
        panel.contentView = host
        model.onHover = { [weak self] inside in self?.hoverChanged(inside) }
        model.onClick = { [weak self] in self?.markSaid() }
        model.onClose = { [weak self] in self?.hide() }
        screenObserver = NotificationCenter.default.addObserver(
            forName: NSApplication.didChangeScreenParametersNotification, object: nil, queue: .main
        ) { [weak self] _ in MainActor.assumeIsolated { self?.screensChanged() } }
    }

    /// A display was plugged in, unplugged or rearranged: show the same Remembrance again where it now belongs.
    private func screensChanged() {
        guard clock.isShowing, let remembrance = model.remembrance else { return }
        hideTask?.cancel()
        panel.orderOut(nil)
        clock.hide(at: .now)
        model.phase = .closed
        screen = nil
        show(remembrance)
    }

    /// Closes any open Pill at once so the next one starts clean in the new style.
    func setStyle(_ choice: PillStyleChoice) {
        self.choice = choice
        restyle()
    }

    /// The open Pill closes so it never shows a mix of two languages.
    func setLanguage(_ language: Language) {
        self.language = language
        restyle()
    }

    private func restyle() {
        let newStyle = choice.style(in: language)
        hideTask?.cancel()
        panel.orderOut(nil)
        clock.hide(at: .now)
        model.phase = .closed
        style = newStyle
        model.style = newStyle
    }

    func show(_ remembrance: Remembrance) {
        let isShowing = clock.isShowing
        // A Pill already up stays on its screen; a new one follows the mouse.
        let mouseScreen = NSScreen.screens.first { NSMouseInRect(NSEvent.mouseLocation, $0.frame, false) }
        guard let screen = (isShowing ? screen : nil) ?? mouseScreen ?? NSScreen.main else { return }
        let info = ScreenInfo(screen)
        let size = style.largestSize(for: remembrance, on: info)
        var frame = NSRect(x: screen.frame.midX - size.width / 2 - margin,
                           y: screen.frame.maxY - size.height - margin,
                           width: size.width + margin * 2, height: size.height + margin)

        if isShowing {
            // Never shrink mid-animation, or the old Pill gets cut off.
            frame = frame.union(panel.frame)
            panel.setFrame(frame, display: true)
            withAnimation(Motion.hover) {
                model.remembrance = remembrance
                model.said = nil
            }
        } else {
            panel.setFrame(frame, display: false)
            model.screen = info
            model.said = nil
            model.remembrance = remembrance
            model.phase = .closed
            panel.orderFrontRegardless()
            // Let the closed Pill render once so the growth animates.
            DispatchQueue.main.async { [model] in
                withAnimation(Motion.open) { model.phase = .open }
            }
        }
        self.screen = screen
        clock.show(at: .now)
        clockChanged()
    }

    func hide() {
        guard clock.isShowing else { return }
        clock.hide(at: .now)
        clockChanged()
        withAnimation(Motion.close) { model.phase = .closed }
        Task { [weak self] in
            try? await Task.sleep(for: Motion.seconds(0.55))
            guard let self, !self.clock.isShowing else { return }
            self.panel.orderOut(nil)
        }
    }

    /// Counts it once, lets the moon pulse, then closes gently.
    private func markSaid() {
        guard clock.isShowing, model.said == nil else { return }
        let count = onSaid()
        withAnimation(Motion.hover) {
            model.said = count
            // Opens the card if it was folded, so the count can be seen.
            model.phase = .hovered
        }
        hideTask?.cancel()
        hideTask = Task { [weak self] in
            try? await Task.sleep(for: Motion.seconds(1.4))
            guard !Task.isCancelled else { return }
            self?.hide()
        }
    }

    private func hoverChanged(_ inside: Bool) {
        // Once said, the Pill is on its way out; moving the mouse shouldn't fold it back.
        guard clock.isShowing, model.said == nil else { return }
        clock.hover(inside, at: .now)
        clockChanged()
        withAnimation(Motion.hover) {
            model.phase = inside ? .hovered : .open
        }
    }

    /// Sets one alarm for when the Pill Clock runs out.
    private func clockChanged() {
        hideTask?.cancel()
        guard let hidesAt = clock.hidesAt else { return }
        hideTask = Task { [weak self] in
            try? await Task.sleep(for: .seconds(max(0, hidesAt.timeIntervalSinceNow)))
            guard !Task.isCancelled else { return }
            self?.hide()
        }
    }
}

@MainActor @Observable
final class PillModel {
    var style: SizedStyle
    var remembrance: Remembrance?
    var screen: ScreenInfo?
    var phase = PillPhase.closed
    /// Today's count, once this Pill has been tapped.
    var said: Int?
    var onHover: (Bool) -> Void = { _ in }
    var onClick: () -> Void = {}
    var onClose: () -> Void = {}

    init(style: SizedStyle) { self.style = style }
}

private struct PillView: View {
    let model: PillModel

    var body: some View {
        Group {
            if let remembrance = model.remembrance, let screen = model.screen {
                model.style.pill(for: remembrance, on: screen, phase: model.phase,
                                 said: model.said, onClose: model.onClose)
                    .onHover { model.onHover($0) }
                    .onTapGesture { model.onClick() }
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
    }
}
