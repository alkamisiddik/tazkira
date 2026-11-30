import AppKit
import SwiftUI
import TazkiraCore

struct PillShape: Equatable {
    var width: CGFloat
    var height: CGFloat
    var bottomRadius: CGFloat
    var opacity: Double = 1
    /// How far the top corners flare out into the menu bar, like the real notch.
    var topRadius: CGFloat = 0
}

struct ScreenInfo {
    var hasNotch: Bool
    var notchWidth: CGFloat
    var notchHeight: CGFloat
    init(_ screen: NSScreen) {
        // For checking notched layouts by hand: open Tazkira.app --args -fakeNotch YES
        let notch = Notch.measure(screenWidth: screen.frame.width, topInset: screen.safeAreaInsets.top,
                                  leftArea: screen.auxiliaryTopLeftArea?.width,
                                  rightArea: screen.auxiliaryTopRightArea?.width,
                                  fake: UserDefaults.standard.bool(forKey: "fakeNotch"))
        hasNotch = notch != nil
        notchWidth = notch?.width ?? 0
        notchHeight = notch?.height ?? 0
    }
}

enum PillPhase { case closed, open, hovered }

/// A black shape hanging from the top edge, square on top and rounded below.
struct TopPill<Outline: Shape>: View {
    let shape: PillShape
    let outline: Outline
    let isOpen: Bool
    let content: AnyView

    var body: some View {
        outline
            .fill(.black)
            .overlay(alignment: .top) {
                content.modifier(Reveal(shown: isOpen))
            }
            .clipShape(outline)
            .frame(width: shape.width, height: shape.height)
            .opacity(shape.opacity)
            .shadow(color: .black.opacity(isOpen ? 0.35 : 0), radius: 20, y: 14)
            .contentShape(outline)
    }
}

@MainActor
func fittingHeight(of view: some View, width: CGFloat) -> CGFloat {
    ceil(NSHostingView(rootView: view.frame(width: width)).fittingSize.height)
}

@MainActor
func fittingWidth(of view: some View) -> CGFloat {
    ceil(NSHostingView(rootView: view.fixedSize()).fittingSize.width)
}

extension Remembrance {
    var kindAndSource: String { "\(kind.rawValue) · \(source)" }
}

extension Language {
    /// What Settings calls this language.
    var name: String {
        switch self {
        case .english: "English"
        case .bangla: "বাংলা"
        }
    }
}

extension Text {
    // Bangla has no true italic, and a fake slant looks broken.
    func soundStyle(_ language: Language) -> Text { italic(language == .english) }
}

extension PillStyleChoice {
    func style(in language: Language) -> SizedStyle {
        var style = self.style
        style.language = language
        return style
    }

    var style: SizedStyle {
        switch self {
        case .quiet: SizedStyle(size: .quiet)
        case .oneLine: SizedStyle(size: .oneLine)
        case .full: SizedStyle(size: .full)
        }
    }
}

/// Amiri when it is bundled with the app, otherwise the system's Arabic font.
enum ArabicFont {
    static func registerBundledFonts() {
        let urls = (Bundle.main.urls(forResourcesWithExtension: "ttf", subdirectory: nil) ?? [])
        for url in urls { CTFontManagerRegisterFontsForURL(url as CFURL, .process, nil) }
    }
    static func font(size: CGFloat) -> Font {
        NSFont(name: "Amiri-Regular", size: size) != nil
            ? .custom("Amiri-Regular", size: size) : .custom("Geeza Pro", size: size)
    }
}
