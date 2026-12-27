import ServiceManagement
import SwiftUI

struct SettingsView: View {
    let engine: Engine
    let menuBar: MenuBar
    @State private var isAllowed = AXIsProcessTrusted()
    @State private var isEnabled: Bool
    @State private var showsMenuBarIcon: Bool
    @State private var startsAtLogin = SMAppService.mainApp.status == .enabled
    @State private var loginProblem: String?
    private let tick = Timer.publish(every: 1, on: .main, in: .common).autoconnect()

    init(engine: Engine, menuBar: MenuBar) {
        self.engine = engine
        self.menuBar = menuBar
        _isEnabled = State(initialValue: engine.isEnabled)
        _showsMenuBarIcon = State(initialValue: menuBar.isVisible)
    }

    var body: some View {
        VStack(spacing: 0) {
            header
            Form {
                if !isAllowed { permission }
                Section {
                    Toggle("Enabled", isOn: $isEnabled)
                    Toggle("Start at login", isOn: Binding(get: { startsAtLogin }, set: setStartsAtLogin))
                    if let loginProblem { Text(loginProblem).font(.caption).foregroundStyle(.red) }
                    Toggle(isOn: $showsMenuBarIcon) {
                        Text("Show in menu bar")
                        Text("If hidden, open AutoFillMyCode again from Spotlight or Applications to get back here.")
                    }
                }
            }
            .formStyle(.grouped)
            .scrollDisabled(true)
            .fixedSize(horizontal: false, vertical: true)
            HStack {
                Text("Version \(Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "dev")")
                    .font(.caption).foregroundStyle(.secondary)
                Spacer()
                Button("Quit") { NSApp.terminate(nil) }
            }
            .padding(.horizontal, 20).padding(.bottom, 16)
        }
        .frame(width: 420)
        .onChange(of: isEnabled) { _, on in
            if engine.isEnabled != on { engine.isEnabled = on }
            menuBar.update()
        }
        .onChange(of: showsMenuBarIcon) { _, on in menuBar.isVisible = on }
        .onReceive(tick) { _ in
            isAllowed = AXIsProcessTrusted()
            isEnabled = engine.isEnabled
            startsAtLogin = SMAppService.mainApp.status == .enabled
        }
    }

    private var header: some View {
        VStack(spacing: 12) {
            Text("AutoFillMyCode").font(.system(size: 22, weight: .bold)).foregroundStyle(.white)
            BarView(state: .ready).compositingGroup().shadow(color: .black.opacity(0.3), radius: 8, y: 3)
                .accessibilityHidden(true)
            Text(isAllowed ? "When Apple shows a code, click this bar or press ⌘↩." : "Fills in the iCloud Passwords code for you.")
                .font(.callout).foregroundStyle(.white.opacity(0.85))
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 24)
        .background(LinearGradient(colors: [Color(red: 0.13, green: 0.14, blue: 0.36), .brandBottom],
                                   startPoint: .top, endPoint: .bottom))
    }

    private var permission: some View {
        Section {
            VStack(alignment: .leading, spacing: 8) {
                Label("One step left: allow Accessibility", systemImage: "hand.raised.fill").font(.headline)
                Text("It lets the app read Apple's code and type it into the popup. It never sees your passwords.")
                    .foregroundStyle(.secondary)
                Button("Allow Accessibility…") {
                    AXIsProcessTrustedWithOptions([kAXTrustedCheckOptionPrompt.takeUnretainedValue(): true] as CFDictionary)
                }
                .buttonStyle(.borderedProminent).tint(.brandTop)
            }
        }
    }

    private func setStartsAtLogin(_ on: Bool) {
        do {
            if on { try SMAppService.mainApp.register() } else { try SMAppService.mainApp.unregister() }
            loginProblem = nil
        } catch {
            loginProblem = "macOS didn't allow this. Check System Settings → General → Login Items."
        }
        startsAtLogin = SMAppService.mainApp.status == .enabled
    }
}
