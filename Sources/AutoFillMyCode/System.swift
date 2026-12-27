import AppKit
import ApplicationServices
import AutoFillMyCodeCore
import Security

/// Small wrappers around the Accessibility API.
enum AX {
    static func app(_ pid: pid_t) -> AXUIElement {
        let root = AXUIElementCreateApplication(pid)
        AXUIElementSetMessagingTimeout(root, 0.75)
        return root
    }
    static func value(_ element: AXUIElement, _ key: String) -> CFTypeRef? {
        var value: CFTypeRef?
        AXUIElementCopyAttributeValue(element, key as CFString, &value)
        return value
    }
    static func text(_ element: AXUIElement, _ key: String) -> String {
        value(element, key) as? String ?? ""
    }
    static func element(_ element: AXUIElement, _ key: String) -> AXUIElement? {
        guard let value = value(element, key), CFGetTypeID(value) == AXUIElementGetTypeID() else { return nil }
        return (value as! AXUIElement)
    }
    static func elements(_ element: AXUIElement, _ key: String) -> [AXUIElement] {
        value(element, key) as? [AXUIElement] ?? []
    }
    static func url(_ element: AXUIElement) -> String {
        let raw = value(element, kAXURLAttribute)
        return (raw as? URL)?.absoluteString ?? raw as? String ?? ""
    }
    static func frame(_ element: AXUIElement) -> CGRect? {
        guard let position = value(element, kAXPositionAttribute), CFGetTypeID(position) == AXValueGetTypeID(),
              let size = value(element, kAXSizeAttribute), CFGetTypeID(size) == AXValueGetTypeID() else { return nil }
        var frame = CGRect.zero
        guard AXValueGetValue(position as! AXValue, .cgPoint, &frame.origin),
              AXValueGetValue(size as! AXValue, .cgSize, &frame.size) else { return nil }
        return frame
    }
}

/// Confirms running apps by code signature, so a renamed or fake app is never trusted.
final class Trust {
    private var verified: [pid_t: Date] = [:]

    func isGenuine(_ app: NSRunningApplication, _ requirement: String) -> Bool {
        let pid = app.processIdentifier
        let launched = app.launchDate ?? .distantPast
        // Remember successes only, and tie them to the launch time in case a process ID is reused.
        if launched != .distantPast, verified[pid] == launched { return true }
        guard Self.check(pid, requirement) else { verified[pid] = nil; return false }
        verified[pid] = launched
        return true
    }

    func browser(_ app: NSRunningApplication?) -> Browser? {
        guard let app, let browser = Browser.all.first(where: { $0.bundleID == app.bundleIdentifier }),
              isGenuine(app, browser.signatureRequirement) else { return nil }
        return browser
    }

    func helpers() -> [NSRunningApplication] {
        NSWorkspace.shared.runningApplications.filter {
            $0.bundleIdentifier == Helper.bundleID && !$0.isTerminated && isGenuine($0, Helper.signatureRequirement)
        }
    }

    static func check(_ pid: pid_t, _ text: String) -> Bool {
        var code: SecCode?
        var requirement: SecRequirement?
        guard SecCodeCopyGuestWithAttributes(nil, [kSecGuestAttributePid: pid] as CFDictionary, [], &code) == errSecSuccess,
              SecRequirementCreateWithString(text as CFString, [], &requirement) == errSecSuccess,
              let code, let requirement else { return false }
        return SecCodeCheckValidity(code, [], requirement) == errSecSuccess
    }
}

extension HelperTexts {
    /// Reads every translation shipped inside Apple's helper.
    static func load(from bundle: URL) -> HelperTexts {
        var texts = HelperTexts()
        let resources = bundle.appendingPathComponent("Contents/Resources")
        let files = (try? FileManager.default.contentsOfDirectory(at: resources, includingPropertiesForKeys: nil)) ?? []
        func strings(_ url: URL) -> [String: Any] { NSDictionary(contentsOf: url) as? [String: Any] ?? [:] }
        for folder in files where folder.pathExtension == "lproj" {
            texts.add(strings: strings(folder.appendingPathComponent("Localizable.strings")).compactMapValues { $0 as? String })
            texts.add(windowStrings: strings(folder.appendingPathComponent("PairingPINWindowController.strings"))
                .compactMapValues { $0 as? String })
        }
        // Some macOS versions combine all languages into one .loctable file.
        for language in strings(resources.appendingPathComponent("Localizable.loctable")).values {
            texts.add(strings: (language as? [String: Any] ?? [:]).compactMapValues { $0 as? String })
        }
        for language in strings(resources.appendingPathComponent("PairingPINWindowController.loctable")).values {
            texts.add(windowStrings: (language as? [String: Any] ?? [:]).compactMapValues { $0 as? String })
        }
        return texts
    }
}

/// Chromium hides web content from accessibility apps until AXEnhancedUserInterface is set.
/// This holds it only while a code is showing, and leaves it alone if something else turned it on.
final class WebAccessibility {
    private static let key = "AXEnhancedUserInterface"
    private var pid: pid_t?

    func enable(for app: NSRunningApplication) {
        guard app.processIdentifier != pid else { return }
        disable()
        let root = AX.app(app.processIdentifier)
        guard AX.value(root, Self.key) as? Bool != true else { return }
        // Chromium can apply this and still report an error, so always remember to undo it.
        AXUIElementSetAttributeValue(root, Self.key as CFString, kCFBooleanTrue)
        pid = app.processIdentifier
    }

    func disable() {
        guard let pid else { return }
        AXUIElementSetAttributeValue(AX.app(pid), Self.key as CFString, kCFBooleanFalse)
        self.pid = nil
    }
}
