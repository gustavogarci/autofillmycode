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
    @Environment(\.colorScheme) private var colorScheme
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
        VStack(spacing: 12 - BarView.margin) {
            // Two weights, because "llM" is hard to read in one.
            Text("\(Text("AutoFill").fontWeight(.regular))\(Text("MyCode").fontWeight(.bold))")
                .font(.system(size: 24, design: .rounded))
                .accessibilityLabel("AutoFillMyCode")
            BarView(state: .ready("Chrome"))
                .accessibilityHidden(true)
            Text(isAllowed ? "When Apple shows a code, click this bar or press ⌘↩." : "Fills in the iCloud Passwords code for you.")
                .font(.callout).foregroundStyle(.primary.opacity(0.65))
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 24)
        .background(LinearGradient(colors: [.accentColor.opacity(colorScheme == .dark ? 0.34 : 0.26), .accentColor.opacity(0)],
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
                .buttonStyle(.borderedProminent)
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
