import AppKit

/// The optional menu bar icon: status, pause, settings, and quit.
final class MenuBar: NSObject, NSMenuDelegate {
    private let engine: Engine
    private let openSettings: () -> Void
    private var item: NSStatusItem?

    init(engine: Engine, openSettings: @escaping () -> Void) {
        self.engine = engine
        self.openSettings = openSettings
        super.init()
        update()
    }

    var isVisible: Bool {
        get { !UserDefaults.standard.bool(forKey: "hideMenuBarIcon") }
        set { UserDefaults.standard.set(!newValue, forKey: "hideMenuBarIcon"); update() }
    }

    func update() {
        guard isVisible else {
            if let item { NSStatusBar.system.removeStatusItem(item) }
            item = nil
            return
        }
        if item == nil {
            let item = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
            item.button?.image = Self.icon
            item.button?.toolTip = "AutoFillMyCode"
            item.menu = NSMenu()
            item.menu?.delegate = self
            self.item = item
        }
        item?.button?.appearsDisabled = !engine.isEnabled
    }

    func menuNeedsUpdate(_ menu: NSMenu) {
        menu.removeAllItems()
        let status = !AXIsProcessTrusted() ? "Needs Accessibility permission" : engine.isEnabled ? "Ready" : "Paused"
        menu.addItem(withTitle: status, action: nil, keyEquivalent: "")
        menu.addItem(.separator())
        add(to: menu, engine.isEnabled ? "Pause" : "Resume", #selector(togglePause))
        add(to: menu, "Settings…", #selector(settings))
        menu.addItem(.separator())
        add(to: menu, "Quit AutoFillMyCode", #selector(quit))
    }

    private func add(to menu: NSMenu, _ title: String, _ action: Selector) {
        menu.addItem(withTitle: title, action: action, keyEquivalent: "").target = self
    }

    @objc private func togglePause() { engine.isEnabled.toggle(); update() }
    @objc private func settings() { openSettings() }
    @objc private func quit() { NSApp.terminate(nil) }

    /// Six small boxes with the last one solid, matching the app icon.
    static let icon: NSImage = {
        let image = NSImage(size: NSSize(width: 18, height: 18), flipped: true) { _ in
            for index in 0..<6 {
                let box = NSRect(x: 1 + CGFloat(index % 3) * 5.75, y: 3.5 + CGFloat(index / 3) * 6, width: 4.5, height: 5)
                NSColor.black.withAlphaComponent(index == 5 ? 1 : 0.5).setFill()
                NSBezierPath(roundedRect: box, xRadius: 1.4, yRadius: 1.4).fill()
            }
            return true
        }
        image.isTemplate = true
        return image
    }()
}
