import Foundation

/// A browser AutoFillMyCode is willing to type into, identified by its code signature.
public struct Browser: Equatable, Sendable {
    public let name: String
    public let bundleID: String
    public let teamID: String
    /// The name Apple's helper uses in "Enable Password AutoFill for …".
    public let helperName: String
    public let extensionIDs: Set<String>

    /// Requires a genuine Developer ID signature from this browser's vendor.
    public var signatureRequirement: String {
        "identifier \"\(bundleID)\" and anchor apple generic"
            + " and certificate 1[field.1.2.840.113635.100.6.2.6] exists"
            + " and certificate leaf[field.1.2.840.113635.100.6.1.13] exists"
            + " and certificate leaf[subject.OU] = \"\(teamID)\""
    }

    // Apple publishes the extension separately in each store. Edge can install either one.
    static let chromeStoreID = "pejdijmoenmkgeppbflobdenhhabjlaj"
    static let edgeStoreID = "mfbcdcnpokpoajjciilocoachedjkima"

    public static let all = [
        Browser(name: "Chrome", bundleID: "com.google.Chrome", teamID: "EQHXZ8M8AV",
                helperName: "Chrome", extensionIDs: [chromeStoreID]),
        Browser(name: "Edge", bundleID: "com.microsoft.edgemac", teamID: "UBF8T346G9",
                helperName: "Edge", extensionIDs: [edgeStoreID, chromeStoreID]),
    ]
}

/// Apple's helper process, which shows the verification code.
public enum Helper {
    public static let bundleID = "com.apple.PasswordManagerBrowserExtensionHelper"
    public static let signatureRequirement = "identifier \"\(bundleID)\" and anchor apple"
}

public enum Rules {
    /// Returns the six digits if the text is a code such as "123 456", otherwise nil.
    public static func code(in text: String) -> String? {
        let digits = text.filter { !$0.isWhitespace }
        guard digits.utf8.count == 6, digits.utf8.allSatisfy({ (48...57).contains($0) }) else { return nil }
        return digits
    }

    /// True only for the popup page of Apple's own extension.
    public static func isApplePopup(_ url: String, for browser: Browser) -> Bool {
        guard let parts = URLComponents(string: url), let host = parts.host else { return false }
        return parts.scheme == "chrome-extension" && browser.extensionIDs.contains(host)
            && parts.user == nil && parts.password == nil && parts.port == nil
            && parts.percentEncodedPath == "/page_popup.html"
    }

    /// True if box `index` is next: every box before it holds the right digit and the rest are empty.
    public static func isReady(_ boxes: [String], for code: String, at index: Int) -> Bool {
        let digits = code.map(String.init)
        guard boxes.count == 6, digits.count == 6, boxes.indices.contains(index) else { return false }
        return boxes.indices.allSatisfy { $0 < index ? boxes[$0] == digits[$0] : boxes[$0].isEmpty }
    }
}

/// The wording Apple's helper uses in each language, read from the helper itself.
public struct HelperTexts: Equatable, Sendable {
    public private(set) var windowTitles: Set<String> = ["Verification Code"]
    private var headers: [String: Set<String>] = [:]

    public init() {
        for browser in Browser.all { headers[browser.bundleID] = [Self.headerKey(browser)] }
    }

    static func headerKey(_ browser: Browser) -> String { "Enable Password AutoFill for \(browser.helperName)" }

    /// Adds one language's general strings.
    public mutating func add(strings: [String: String]) {
        for browser in Browser.all {
            if let header = strings[Self.headerKey(browser)] { headers[browser.bundleID, default: []].insert(header) }
        }
    }

    /// Adds one language's strings for the code window.
    public mutating func add(windowStrings: [String: String]) {
        windowTitles.formUnion(windowStrings.values)
    }

    public func browser(forHeader text: String) -> Browser? {
        Browser.all.first { headers[$0.bundleID]?.contains(text) == true }
    }

    public var headerCount: Int { headers.values.reduce(0) { $0 + $1.count } }
}
