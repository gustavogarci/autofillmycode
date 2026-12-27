import AppKit
import ApplicationServices
import AutoFillMyCodeCore

/// Apple's window showing the verification code.
struct CodeWindow {
    let browser: Browser
    let code: String
    let window: AXUIElement

    func isSame(as other: CodeWindow) -> Bool {
        browser == other.browser && code == other.code && CFEqual(window, other.window)
    }

    /// Finds the code window, or nil if there is none or it is unclear which one to use.
    static func find(in helpers: [NSRunningApplication], texts: HelperTexts, for wanted: Browser?) -> CodeWindow? {
        var found: [CodeWindow] = []
        for helper in helpers {
            for window in AX.elements(AX.app(helper.processIdentifier), kAXWindowsAttribute)
            where texts.windowTitles.contains(AX.text(window, kAXTitleAttribute)) {
                var codes = Set<String>()
                var browsers: [Browser] = []
                var visited = 0
                func read(_ node: AXUIElement, _ depth: Int) {
                    guard depth < 16, visited < 300 else { return }
                    visited += 1
                    for key in [kAXValueAttribute, kAXTitleAttribute] {
                        let text = AX.text(node, key)
                        if let code = Rules.code(in: text) { codes.insert(code) }
                        if let browser = texts.browser(forHeader: text), !browsers.contains(browser) { browsers.append(browser) }
                    }
                    for child in AX.elements(node, kAXChildrenAttribute) { read(child, depth + 1) }
                }
                read(window, 0)
                guard browsers.count == 1, codes.count == 1, wanted == nil || wanted == browsers[0] else { continue }
                found.append(CodeWindow(browser: browsers[0], code: codes.first!, window: window))
            }
        }
        return found.count == 1 ? found[0] : nil
    }
}

/// The six boxes in Apple's extension popup, when one of them has keyboard focus.
struct Popup {
    let browser: Browser
    let pid: pid_t
    let page: AXUIElement
    let boxes: [AXUIElement]
    let values: [String]
    let focusedBox: Int

    func isSame(as other: Popup) -> Bool {
        browser == other.browser && pid == other.pid && CFEqual(page, other.page)
            && boxes.count == other.boxes.count && zip(boxes, other.boxes).allSatisfy { CFEqual($0, $1) }
    }

    static func focused(_ trust: Trust) -> Popup? {
        guard let app = NSWorkspace.shared.frontmostApplication, let browser = trust.browser(app),
              let focus = AX.element(AXUIElementCreateSystemWide(), kAXFocusedUIElementAttribute),
              AX.text(focus, kAXRoleAttribute) == kAXTextFieldRole else { return nil }
        var pid: pid_t = 0
        guard AXUIElementGetPid(focus, &pid) == .success, pid == app.processIdentifier,
              let page = page(containing: focus), Rules.isApplePopup(AX.url(page), for: browser),
              let boxes = boxes(in: page), let index = boxes.firstIndex(where: { CFEqual($0, focus) }) else { return nil }
        return Popup(browser: browser, pid: pid, page: page, boxes: boxes,
                     values: boxes.map { AX.text($0, kAXValueAttribute) }, focusedBox: index)
    }

    private static func page(containing element: AXUIElement) -> AXUIElement? {
        var node: AXUIElement? = element
        for _ in 0..<24 {
            guard let current = node else { return nil }
            if AX.text(current, kAXRoleAttribute) == "AXWebArea" { return current }
            node = AX.element(current, kAXParentAttribute)
        }
        return nil
    }

    private static func boxes(in page: AXUIElement) -> [AXUIElement]? {
        var boxes: [AXUIElement] = []
        var visited = 0
        var expected = true
        func walk(_ node: AXUIElement, _ depth: Int) {
            guard depth < 20, visited < 256 else { expected = false; return }
            visited += 1
            let role = AX.text(node, kAXRoleAttribute)
            // Apple's popup has no embedded pages, so another one means this isn't it.
            if role == "AXWebArea", !CFEqual(node, page) { expected = false; return }
            if role == kAXTextFieldRole { boxes.append(node) }
            for child in AX.elements(node, kAXChildrenAttribute) { walk(child, depth + 1) }
        }
        walk(page, 0)
        guard expected, boxes.count == 6 else { return nil }
        for (index, box) in boxes.enumerated() {
            let id = AX.text(box, "AXDOMIdentifier")
            guard AX.value(box, kAXEnabledAttribute) as? Bool == true, id.isEmpty || id == "PIN\(index)" else { return nil }
        }
        return boxes
    }
}
