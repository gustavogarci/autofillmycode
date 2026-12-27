import AppKit
import Carbon
import AutoFillMyCodeCore

/// Watches for Apple's code window and, only when the user asks, types the code into Apple's popup.
final class Engine {
    private let trust = Trust()
    private let webAccessibility = WebAccessibility()
    private let bar = Bar()
    private var texts: HelperTexts?
    private var timer: Timer?
    private var activity: NSObjectProtocol?

    private var pending: CodeWindow?
    private var problem: String?
    private var isFilling = false
    /// The last window filled, plus a fingerprint so the code itself isn't kept.
    private var filled: (window: AXUIElement, fingerprint: Int)?

    private var hotKey: EventHotKeyRef?
    private var hotKeyHandler: EventHandlerRef?

    var isEnabled: Bool {
        get { !UserDefaults.standard.bool(forKey: "paused") }
        set { UserDefaults.standard.set(!newValue, forKey: "paused"); refresh() }
    }

    func start() {
        installHotKeyHandler()
        bar.onClick = { [weak self] in self?.fill() }
        // Without this, macOS slows the timer down and the bar appears late.
        activity = ProcessInfo.processInfo.beginActivity(options: .userInitiatedAllowingIdleSystemSleep,
                                                         reason: "Watching for a verification code")
        NSWorkspace.shared.notificationCenter.addObserver(forName: NSWorkspace.didActivateApplicationNotification,
                                                          object: nil, queue: .main) { [weak self] _ in self?.refresh() }
        let timer = Timer(timeInterval: 0.5, repeats: true) { [weak self] _ in autoreleasepool { self?.refresh() } }
        timer.tolerance = 0.1
        RunLoop.main.add(timer, forMode: .common)
        self.timer = timer
        refresh()
    }

    func stop() {
        timer?.invalidate()
        reset()
    }

    // MARK: Watching

    private func refresh() {
        guard !isFilling else { return }
        let front = trust.browser(NSWorkspace.shared.frontmostApplication)
        guard isEnabled, AXIsProcessTrusted(), let found = findCode(for: front) else {
            reset()
            filled = nil
            return
        }
        if let filled, CFEqual(filled.window, found.window), filled.fingerprint == found.code.hashValue { return }
        if pending?.isSame(as: found) != true {
            pending = found
            problem = nil
        }
        if let app = NSWorkspace.shared.runningApplications.first(where: { trust.browser($0) == found.browser }) {
            webAccessibility.enable(for: app)
        }
        // Only claim ⌘↩ while the browser or Apple's window is in front, so other apps keep it.
        let helperInFront = NSWorkspace.shared.frontmostApplication?.bundleIdentifier == Helper.bundleID
        setHotKey(front == found.browser || helperInFront)
        bar.show(problem.map(BarState.problem) ?? .ready(found.browser.name), below: found.window)
    }

    private func findCode(for browser: Browser?) -> CodeWindow? {
        let helpers = trust.helpers()
        guard let bundle = helpers.first?.bundleURL else { return nil }
        let texts = self.texts ?? HelperTexts.load(from: bundle)
        self.texts = texts
        return CodeWindow.find(in: helpers, texts: texts, for: browser)
    }

    private func reset() {
        pending = nil
        problem = nil
        setHotKey(false)
        bar.orderOut(nil)
        webAccessibility.disable()
    }

    // MARK: Filling

    func fill() {
        guard !isFilling, let target = pending else { return }
        isFilling = true
        setHotKey(false)
        bar.show(.filling(0), below: target.window)
        waitUntilReady(target, attempts: 40)
    }

    /// Waits up to two seconds for ⌘ to be released and for the browser to reveal the boxes.
    private func waitUntilReady(_ target: CodeWindow, attempts: Int) {
        let keys = CGEventSource.flagsState(.combinedSessionState)
        let holdingKeys = !keys.intersection([.maskCommand, .maskControl, .maskAlternate, .maskShift]).isEmpty
        let popup = holdingKeys ? nil : Popup.focused(trust)
        if let popup, popup.browser == target.browser {
            guard Rules.isReady(popup.values, for: target.code, at: popup.focusedBox) else {
                return fail("Clear the boxes, then try again")
            }
            return type(target, into: popup, box: popup.focusedBox)
        }
        guard attempts > 0 else {
            return fail(holdingKeys ? "Let go of ⌘, then try again" : "Click the first box in \(target.browser.name), then try again")
        }
        after(0.05) { $0.waitUntilReady(target, attempts: attempts - 1) }
    }

    /// Types one digit, after checking again that everything is still exactly as expected.
    private func type(_ target: CodeWindow, into popup: Popup, box: Int, retries: Int = 20) {
        guard isEnabled, let current = findCode(for: target.browser), current.isSame(as: target),
              let now = Popup.focused(trust), now.isSame(as: popup) else {
            return fail("Stopped because something changed. Try again")
        }
        guard now.focusedBox == box, Rules.isReady(now.values, for: target.code, at: box) else {
            // The previous digit may not have landed yet.
            let previousPending = box > 0 && (now.focusedBox == box - 1 || now.focusedBox == box)
                && (Rules.isReady(now.values, for: target.code, at: box - 1) || Rules.isReady(now.values, for: target.code, at: box))
            guard previousPending, retries > 0 else { return fail("Clear the boxes, then try again") }
            return after(0.025) { $0.type(target, into: popup, box: box, retries: retries - 1) }
        }
        var digit = Array(target.code.utf16)[box]
        guard let down = CGEvent(keyboardEventSource: nil, virtualKey: 0, keyDown: true),
              let up = CGEvent(keyboardEventSource: nil, virtualKey: 0, keyDown: false) else {
            return fail("macOS blocked typing. Try again")
        }
        for event in [down, up] {
            event.flags = []
            event.keyboardSetUnicodeString(stringLength: 1, unicodeString: &digit)
            event.postToPid(now.pid)
        }
        bar.show(box < 5 ? .filling(box + 1) : .done, below: target.window)
        if box < 5 {
            after(0.05) { $0.type(target, into: popup, box: box + 1) }
        } else {
            filled = (target.window, target.code.hashValue)
            webAccessibility.disable()
            finish(target.window, checks: 20)
        }
    }

    /// Shows "Filled" for up to half a second, but never longer than Apple's window stays open.
    private func finish(_ window: AXUIElement, checks: Int) {
        guard checks > 0, AX.frame(window) != nil else {
            isFilling = false
            return reset()
        }
        after(0.025) { $0.finish(window, checks: checks - 1) }
    }

    private func fail(_ message: String) {
        isFilling = false
        problem = message
        refresh()
    }

    private func after(_ delay: TimeInterval, _ action: @escaping (Engine) -> Void) {
        DispatchQueue.main.asyncAfter(deadline: .now() + delay) { [weak self] in
            if let self { action(self) }
        }
    }

    // MARK: ⌘↩

    private func installHotKeyHandler() {
        var pressed = EventTypeSpec(eventClass: OSType(kEventClassKeyboard), eventKind: UInt32(kEventHotKeyPressed))
        InstallEventHandler(GetApplicationEventTarget(), { _, _, context in
            if let context { Unmanaged<Engine>.fromOpaque(context).takeUnretainedValue().fill() }
            return noErr
        }, 1, &pressed, Unmanaged.passUnretained(self).toOpaque(), &hotKeyHandler)
    }

    private func setHotKey(_ active: Bool) {
        if active, hotKey == nil {
            RegisterEventHotKey(UInt32(kVK_Return), UInt32(cmdKey), EventHotKeyID(signature: 0x464D_4344, id: 1),
                                GetApplicationEventTarget(), 0, &hotKey)
        } else if !active, let key = hotKey {
            UnregisterEventHotKey(key)
            hotKey = nil
        }
    }
}
