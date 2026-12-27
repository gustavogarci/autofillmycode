import ServiceManagement
import SwiftUI

struct SettingsView: View {
    let engine: Engine
    @State private var isAllowed = AXIsProcessTrusted()
    @State private var isEnabled: Bool
    @State private var startsAtLogin = SMAppService.mainApp.status == .enabled
    @State private var loginProblem: String?
    private let tick = Timer.publish(every: 1, on: .main, in: .common).autoconnect()

    init(engine: Engine) {
        self.engine = engine
        _isEnabled = State(initialValue: engine.isEnabled)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack(spacing: 12) {
                Image(nsImage: NSApp.applicationIconImage).resizable().frame(width: 52, height: 52)
                VStack(alignment: .leading, spacing: 2) {
                    Text("FillMyCode").font(.title2.bold())
                    Text("Fills in the iCloud Passwords code in Chrome and Edge.").foregroundStyle(.secondary)
                }
            }
            Divider()
            if isAllowed {
                Label("Ready. When a code appears, click the bar below it or press ⌘↩.", systemImage: "checkmark.circle.fill")
                    .foregroundStyle(.green)
            } else {
                VStack(alignment: .leading, spacing: 8) {
                    Label("One step left: allow Accessibility", systemImage: "exclamationmark.triangle.fill")
                        .foregroundStyle(.orange)
                    Text("FillMyCode needs it to read Apple's code window and type into the popup. It never sees your passwords.")
                        .font(.callout).foregroundStyle(.secondary)
                    Button("Allow Accessibility…") {
                        AXIsProcessTrustedWithOptions([kAXTrustedCheckOptionPrompt.takeUnretainedValue(): true] as CFDictionary)
                    }
                }
            }
            Toggle("Enabled", isOn: $isEnabled)
                .onChange(of: isEnabled) { _, on in engine.isEnabled = on }
            VStack(alignment: .leading, spacing: 4) {
                Toggle("Start at login", isOn: Binding(get: { startsAtLogin }, set: setStartsAtLogin))
                if let loginProblem { Text(loginProblem).font(.caption).foregroundStyle(.red) }
            }
            Divider()
            HStack {
                Text("Version \(Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "dev")")
                    .font(.caption).foregroundStyle(.secondary)
                Spacer()
                Button("Quit FillMyCode") { NSApp.terminate(nil) }
            }
        }
        .fixedSize(horizontal: false, vertical: true)
        .padding(20)
        .frame(width: 400)
        .onReceive(tick) { _ in
            isAllowed = AXIsProcessTrusted()
            startsAtLogin = SMAppService.mainApp.status == .enabled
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
