import AppKit

/// The small bar shown under Apple's code window. It never takes keyboard focus from the browser.
final class Bar: NSPanel {
    var onClick: (() -> Void)?
    private let label = NSTextField(labelWithString: "")
    private let icon = NSImageView()

    init() {
        super.init(contentRect: NSRect(x: 0, y: 0, width: 200, height: 34),
                   styleMask: [.borderless, .nonactivatingPanel], backing: .buffered, defer: false)
        isOpaque = false
        backgroundColor = .clear
        hasShadow = true
        level = .floating
        collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary]
        hidesOnDeactivate = false

        let content = ClickView(frame: frame)
        content.onClick = { [weak self] in self?.onClick?() }
        content.wantsLayer = true
        content.layer?.backgroundColor = NSColor(white: 0.16, alpha: 1).cgColor
        content.layer?.cornerRadius = 10
        content.layer?.cornerCurve = .continuous
        content.setAccessibilityElement(true)
        content.setAccessibilityRole(.button)
        contentView = content

        icon.image = NSApp.applicationIconImage
        icon.frame = NSRect(x: 8, y: 6, width: 22, height: 22)
        icon.setAccessibilityElement(false)
        label.font = .systemFont(ofSize: 12, weight: .medium)
        label.textColor = NSColor(white: 0.94, alpha: 1)
        label.setAccessibilityElement(false)
        content.addSubview(icon)
        content.addSubview(label)
    }

    override var canBecomeKey: Bool { false }
    override var canBecomeMain: Bool { false }

    func show(_ text: String, below window: AXUIElement) {
        guard let target = AX.frame(window), let screen = NSScreen.screens.first else { orderOut(nil); return }
        if label.stringValue != text {
            label.stringValue = text
            label.sizeToFit()
            contentView?.setAccessibilityLabel(text)
        }
        let size = NSSize(width: label.frame.width + 52, height: 34)
        label.setFrameOrigin(NSPoint(x: 38, y: (size.height - label.frame.height) / 2))
        // Accessibility measures from the top of the main screen, AppKit from the bottom.
        let origin = NSPoint(x: target.midX - size.width / 2, y: screen.frame.maxY - target.maxY - size.height - 6)
        let frame = NSRect(origin: origin, size: size)
        if self.frame != frame { setFrame(frame, display: true) }
        orderFrontRegardless()
    }
}

private final class ClickView: NSView {
    var onClick: (() -> Void)?
    override func acceptsFirstMouse(for event: NSEvent?) -> Bool { true }
    override func hitTest(_ point: NSPoint) -> NSView? { frame.contains(point) ? self : nil }
    override func mouseDown(with event: NSEvent) {}
    override func mouseUp(with event: NSEvent) {
        if bounds.contains(convert(event.locationInWindow, from: nil)) { onClick?() }
    }
    override func accessibilityPerformPress() -> Bool { onClick?(); return true }
    override func resetCursorRects() { addCursorRect(bounds, cursor: .pointingHand) }
}
