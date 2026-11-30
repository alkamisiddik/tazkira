import AppKit
import SwiftUI
import TazkiraCore

/// A painted notch on screens without one, for checking notched layouts by hand. Off unless -fakeNotch YES.
@MainActor
final class FakeNotch {
    private var panels: [NSPanel] = []
    private var observer: NSObjectProtocol?

    init() {
        guard UserDefaults.standard.bool(forKey: "fakeNotch") else { return }
        rebuild()
        observer = NotificationCenter.default.addObserver(
            forName: NSApplication.didChangeScreenParametersNotification, object: nil, queue: .main
        ) { [weak self] _ in MainActor.assumeIsolated { self?.rebuild() } }
    }

    private func rebuild() {
        panels.forEach { $0.orderOut(nil) }
        panels = NSScreen.screens.filter { $0.safeAreaInsets.top == 0 }.map(panel(on:))
    }

    private func panel(on screen: NSScreen) -> NSPanel {
        let size = Notch.fake
        let frame = NSRect(x: screen.frame.midX - size.width / 2, y: screen.frame.maxY - size.height,
                           width: size.width, height: size.height)
        let panel = NSPanel(contentRect: frame, styleMask: [.borderless, .nonactivatingPanel],
                            backing: .buffered, defer: false)
        panel.isOpaque = false
        panel.backgroundColor = .clear
        panel.hasShadow = false
        panel.ignoresMouseEvents = true
        // Above the Pill, like the real camera housing.
        panel.level = NSWindow.Level(rawValue: NSWindow.Level.mainMenu.rawValue + 4)
        panel.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .stationary, .ignoresCycle]
        let outline = NotchOutline(topRadius: 6, bottomRadius: 12)
        // The faint red edge is there so nobody mistakes it for real hardware.
        let host = NSHostingView(rootView: outline.fill(.black).overlay(outline.stroke(.red.opacity(0.5))))
        host.sizingOptions = []
        panel.contentView = host
        panel.orderFrontRegardless()
        return panel
    }
}
