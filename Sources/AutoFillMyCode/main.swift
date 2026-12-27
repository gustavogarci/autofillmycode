import AppKit
import AutoFillMyCodeCore
import SwiftUI

final class AppDelegate: NSObject, NSApplicationDelegate {
    private let engine = Engine()
    private lazy var menuBar = MenuBar(engine: engine) { [weak self] in self?.showSettings() }
    private var window: NSWindow?

    func applicationDidFinishLaunching(_ notification: Notification) {
        let event = NSAppleEventManager.shared().currentAppleEvent
        let openedAtLogin = event?.eventID == AEEventID(kAEOpenApplication)
            && event?.paramDescriptor(forKeyword: AEKeyword(keyAEPropData))?.enumCodeValue == OSType(keyAELaunchedAsLogInItem)
        engine.start()
        menuBar.update()
        if !openedAtLogin || !AXIsProcessTrusted() { showSettings() }
    }

    func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows: Bool) -> Bool {
        showSettings()
        return false
    }

    func applicationWillTerminate(_ notification: Notification) { engine.stop() }

    private func showSettings() {
        if window == nil {
            let window = NSWindow(contentViewController: NSHostingController(rootView: SettingsView(engine: engine, menuBar: menuBar)))
            window.title = "AutoFillMyCode"
            window.styleMask = [.titled, .closable]
            window.isReleasedWhenClosed = false
            window.center()
            self.window = window
        }
        NSApp.activate(ignoringOtherApps: true)
        window?.makeKeyAndOrderFront(nil)
    }
}

/// `AutoFillMyCode --check` prints what the app can recognize on this Mac. It never reads or prints a code.
func printCheck() {
    let trust = Trust()
    print("macOS \(ProcessInfo.processInfo.operatingSystemVersionString)")
    for browser in Browser.all {
        let running = NSWorkspace.shared.runningApplications.filter { $0.bundleIdentifier == browser.bundleID }
        print("\(browser.name): \(running.isEmpty ? "not running" : running.allSatisfy { trust.browser($0) == browser } ? "running, signature OK" : "running, signature NOT trusted")")
    }
    let helpers = trust.helpers()
    print("Apple's helper: \(helpers.isEmpty ? "not running, or signature not trusted" : "running, signature OK")")
    if let bundle = helpers.first?.bundleURL {
        let texts = HelperTexts.load(from: bundle)
        print("Translations: \(texts.headerCount) headings, \(texts.windowTitles.count) window texts")
    }
}

if CommandLine.arguments.contains("--check") {
    printCheck()
    exit(0)
}
let app = NSApplication.shared
app.setActivationPolicy(.accessory)
let delegate = AppDelegate()
app.delegate = delegate
app.run()
