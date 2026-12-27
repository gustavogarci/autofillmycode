import AppKit
import SwiftUI

/// The floating bar under Apple's code window. It never takes keyboard focus from the browser.
final class Bar: NSPanel {
    var onClick: (() -> Void)?
    private let content = NSHostingView(rootView: BarView(state: .ready))
    private let clicks = ClickView()

    init() {
        super.init(contentRect: NSRect(origin: .zero, size: content.fittingSize),
                   styleMask: [.borderless, .nonactivatingPanel], backing: .buffered, defer: false)
        isOpaque = false
        backgroundColor = .clear
        hasShadow = true
        level = .floating
        collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary]
        hidesOnDeactivate = false
        contentView = content
        clicks.frame = content.bounds
        clicks.autoresizingMask = [.width, .height]
        clicks.onClick = { [weak self] in self?.onClick?() }
        content.addSubview(clicks)
    }

    override var canBecomeKey: Bool { false }
    override var canBecomeMain: Bool { false }

    func show(_ state: BarState, below window: AXUIElement) {
        if content.rootView.state != state { content.rootView = BarView(state: state) }
        let size = content.fittingSize
        var origin = NSPoint(x: frame.midX - size.width / 2, y: frame.minY)
        if let target = AX.frame(window), let screen = NSScreen.screens.first {
            // Accessibility measures from the top of the main screen, AppKit from the bottom.
            origin = NSPoint(x: target.midX - size.width / 2, y: screen.frame.maxY - target.maxY - size.height - 8)
        } else if state != .done {
            // Apple's window has closed. Only the "Filled" message may outlive it.
            orderOut(nil)
            return
        }
        let frame = NSRect(origin: origin, size: size)
        if self.frame != frame { setFrame(frame, display: true) }
        orderFrontRegardless()
        invalidateShadow()
    }
}

/// Catches clicks without activating the app, so the popup stays open.
private final class ClickView: NSView {
    var onClick: (() -> Void)?
    override func acceptsFirstMouse(for event: NSEvent?) -> Bool { true }
    override func hitTest(_ point: NSPoint) -> NSView? { frame.contains(point) ? self : nil }
    override func mouseDown(with event: NSEvent) {}
    override func mouseUp(with event: NSEvent) {
        if bounds.contains(convert(event.locationInWindow, from: nil)) { onClick?() }
    }
    override func resetCursorRects() { addCursorRect(bounds, cursor: .pointingHand) }
}
