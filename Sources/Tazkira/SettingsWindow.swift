import AppKit
import SwiftUI
import TazkiraCore

/// The Settings window; it asks the Scheduler for every change so the rules live in one place.
@MainActor
final class SettingsWindow {
    private var window: NSWindow?
    private let model: SettingsModel

    init(scheduler: Scheduler, onChange: @escaping () -> Void,
         onPickStyle: @escaping (PillStyleChoice) -> Void,
         onPickLanguage: @escaping (Language) -> Void) {
        model = SettingsModel(scheduler: scheduler, onChange: onChange,
                              onPickStyle: onPickStyle, onPickLanguage: onPickLanguage)
    }

    func show() {
        if window == nil {
            let window = NSWindow(contentViewController: NSHostingController(rootView: SettingsView(model: model)))
            window.title = "Tazkira Settings"
            window.styleMask = [.titled, .closable, .resizable]
            window.setContentSize(NSSize(width: 480, height: 600))
            window.isReleasedWhenClosed = false
            window.center()
            self.window = window
        }
        model.refresh()
        NSApp.activate()
        window?.makeKeyAndOrderFront(nil)
    }
}

@MainActor @Observable
final class SettingsModel {
    private let scheduler: Scheduler
    private let onChange: () -> Void
    private let onPickStyle: (PillStyleChoice) -> Void
    private let onPickLanguage: (Language) -> Void
    private(set) var switchedOff: Set<String> = []
    private(set) var pillStyle = PillStyleChoice.full
    private(set) var language = Language.english
    private(set) var opensAtLogin = false
    private(set) var loginNote: String?
    var refusal: String?

    init(scheduler: Scheduler, onChange: @escaping () -> Void,
         onPickStyle: @escaping (PillStyleChoice) -> Void,
         onPickLanguage: @escaping (Language) -> Void) {
        self.scheduler = scheduler
        self.onChange = onChange
        self.onPickStyle = onPickStyle
        self.onPickLanguage = onPickLanguage
    }

    func refresh() {
        switchedOff = scheduler.state.switchedOff
        pillStyle = scheduler.state.pillStyle
        language = scheduler.state.language
        refusal = nil
        readLoginItem()
    }

    var opensAtLoginBinding: Binding<Bool> {
        Binding(
            get: { self.opensAtLogin },
            set: { on in
                do { try LoginItem.set(on) } catch { self.loginNote = "macOS didn’t accept that change. Try again in a moment." }
                self.readLoginItem(keepingNote: true)
            })
    }

    private func readLoginItem(keepingNote: Bool = false) {
        opensAtLogin = LoginItem.isOn || LoginItem.needsApproval
        if LoginItem.needsApproval {
            loginNote = "Allow Tazkira in System Settings › General › Login Items."
        } else if !keepingNote {
            loginNote = nil
        }
    }

    /// Picking the current size again still shows a Preview, so it's easy to look twice.
    func pick(_ choice: PillStyleChoice) {
        // Saved before the switch, so a quit right after still keeps the choice.
        if choice != pillStyle {
            scheduler.setPillStyle(choice)
            pillStyle = choice
            onChange()
        }
        onPickStyle(choice)
    }

    // Saved before the switch, like the Pill Style, so a quit right after keeps the choice.
    var languageBinding: Binding<Language> {
        Binding(
            get: { self.language },
            set: { choice in
                guard choice != self.language else { return }
                self.scheduler.setLanguage(choice)
                self.language = choice
                self.onChange()
                self.onPickLanguage(choice)
            })
    }

    func binding(for id: String) -> Binding<Bool> {
        Binding(
            get: { !self.switchedOff.contains(id) },
            set: { on in
                do {
                    try self.scheduler.setOn(id, on)
                    self.refusal = nil
                    self.onChange()
                } catch {
                    self.refusal = "At least one Remembrance has to stay on, or there would be nothing to show."
                }
                self.switchedOff = self.scheduler.state.switchedOff
            })
    }
}

private struct SettingsView: View {
    @Bindable var model: SettingsModel

    var body: some View {
        Form {
            if let refusal = model.refusal {
                Text(refusal).foregroundStyle(.red)
            }
            Section("General") {
                Toggle("Open Tazkira at login", isOn: model.opensAtLoginBinding)
                if let note = model.loginNote {
                    Text(note).font(.caption).foregroundStyle(.secondary)
                }
            }
            Section {
                HStack(spacing: 12) {
                    ForEach(PillStyleChoice.allCases, id: \.self) { choice in
                        SizeCard(choice: choice, isPicked: model.pillStyle == choice) { model.pick(choice) }
                    }
                }
                .padding(.vertical, 4)
            } header: {
                Text("Pill size")
            } footer: {
                Text("Quiet and One line open into the whole card when you point at them. Tap the card to mark it said.")
                    .font(.caption).foregroundStyle(.secondary)
            }
            Section("Language") {
                Picker("Language", selection: model.languageBinding) {
                    ForEach(Language.allCases, id: \.self) { Text($0.name).tag($0) }
                }
                .pickerStyle(.inline)
                .labelsHidden()
                Text("How the Arabic sounds, and what it means.")
                    .font(.caption).foregroundStyle(.secondary)
            }
            Section("Remembrances") {
                ForEach(BuiltInList.all) { remembrance in
                    Toggle(isOn: model.binding(for: remembrance.id)) {
                        RemembranceRow(remembrance: remembrance, language: model.language)
                    }
                }
            }
        }
        .formStyle(.grouped)
    }
}

private struct RemembranceRow: View {
    let remembrance: Remembrance
    let language: Language

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(remembrance.arabic)
                .font(ArabicFont.font(size: 20))
                .multilineTextAlignment(.trailing)
                .frame(maxWidth: .infinity, alignment: .trailing)
            Text(remembrance.sound(in: language)).soundStyle(language)
            Text(remembrance.meaning(in: language))
            Text("\(remembrance.kind.rawValue) · \(remembrance.source)")
                .font(.caption)
                .foregroundStyle(.secondary)
        }
        .padding(.vertical, 4)
    }
}

/// A small drawing of the top of a screen with the Pill at that size.
private struct SizeCard: View {
    let choice: PillStyleChoice
    let isPicked: Bool
    let pick: () -> Void

    private var blurb: String {
        switch choice {
        case .quiet: "Just a moon"
        case .oneLine: "One line of text"
        case .full: "The whole card"
        }
    }

    var body: some View {
        Button(action: pick) {
            VStack(spacing: 8) {
                scene
                VStack(spacing: 2) {
                    Text(choice.style.name).font(.system(size: 12, weight: .semibold))
                    Text(blurb).font(.system(size: 10)).foregroundStyle(.secondary)
                }
            }
            .padding(8)
            .frame(maxWidth: .infinity)
            .background(RoundedRectangle(cornerRadius: 10).fill(Color.primary.opacity(isPicked ? 0.06 : 0.02)))
            .overlay(RoundedRectangle(cornerRadius: 10)
                .strokeBorder(isPicked ? Color.accentColor : Color.primary.opacity(0.1), lineWidth: isPicked ? 2 : 1))
            .overlay(alignment: .topTrailing) {
                if isPicked {
                    Image(systemName: "checkmark.circle.fill").foregroundStyle(Color.accentColor)
                        .background(Circle().fill(.background))
                        .offset(x: 5, y: -5)
                }
            }
            .contentShape(RoundedRectangle(cornerRadius: 10))
        }
        .buttonStyle(.plain)
        .accessibilityLabel("\(choice.style.name), \(blurb)")
        .accessibilityAddTraits(isPicked ? .isSelected : [])
    }

    private var scene: some View {
        ZStack(alignment: .top) {
            LinearGradient(colors: [Color(red: 0.36, green: 0.42, blue: 0.62), Color(red: 0.72, green: 0.56, blue: 0.62)],
                           startPoint: .topLeading, endPoint: .bottomTrailing)
            Rectangle().fill(.white.opacity(0.25)).frame(height: 7)
            miniPill
        }
        .frame(height: 70)
        .clipShape(RoundedRectangle(cornerRadius: 6))
    }

    private var miniPill: some View {
        let size: CGSize = switch choice {
        case .quiet: CGSize(width: 54, height: 10)
        case .oneLine: CGSize(width: 96, height: 13)
        case .full: CGSize(width: 88, height: 44)
        }
        return NotchOutline(topRadius: 3, bottomRadius: choice == .full ? 10 : 5)
            .fill(.black)
            .frame(width: size.width, height: size.height)
            .overlay(alignment: .top) { marks.padding(.top, choice == .full ? 9 : 3) }
    }

    @ViewBuilder
    private var marks: some View {
        let line = Color.white.opacity(0.7)
        switch choice {
        case .quiet:
            HStack {
                Circle().fill(line).frame(width: 4, height: 4)
                Spacer()
                Capsule().fill(line.opacity(0.6)).frame(width: 8, height: 2)
            }
            .padding(.horizontal, 8)
        case .oneLine:
            HStack(spacing: 3) {
                Circle().fill(line).frame(width: 3, height: 3)
                Capsule().fill(line).frame(width: 34, height: 2.5)
                Capsule().fill(line.opacity(0.6)).frame(width: 26, height: 2)
            }
            .padding(.top, 2)
        case .full:
            VStack(spacing: 4) {
                Capsule().fill(line).frame(width: 46, height: 3.5)
                Capsule().fill(line.opacity(0.7)).frame(width: 36, height: 2)
                Capsule().fill(line.opacity(0.5)).frame(width: 52, height: 2)
            }
        }
    }
}
