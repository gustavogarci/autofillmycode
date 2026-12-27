import AppKit
import SwiftUI

/// The floating bar under Apple's code window. It never takes keyboard focus from the browser.
final class Bar: NSPanel {
    var onClick: (() -> Void)?
    private let content = NSHostingView(rootView: BarView(state: .done))
    private let clicks = ClickView()
    private var entrance = 0
    private var isEntering = false

    init() {
        super.init(contentRect: NSRect(origin: .zero, size: content.fittingSize),
                   styleMask: [.borderless, .nonactivatingPanel], backing: .buffered, defer: false)
        isOpaque = false
        backgroundColor = .clear
        hasShadow = false // BarView draws its own.
        level = .floating
        collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary]
        hidesOnDeactivate = false
        contentView = content
        clicks.frame = content.bounds.insetBy(dx: BarView.margin, dy: BarView.margin)
        clicks.autoresizingMask = [.width, .height]
        clicks.onClick = { [weak self] in self?.onClick?() }
        content.addSubview(clicks)
    }

    override var canBecomeKey: Bool { false }
    override var canBecomeMain: Bool { false }

    func show(_ state: BarState, below window: AXUIElement) {
        let isAppearing = !isVisible
        if isAppearing { entrance += 1 }
        if isAppearing || content.rootView.state != state {
            content.rootView = BarView(state: state, entrance: entrance)
        }
        let size = content.fittingSize
        var origin = NSPoint(x: frame.midX - size.width / 2, y: frame.minY)
        if let target = AX.frame(window), let screen = NSScreen.screens.first {
            // Accessibility measures from the top of the main screen, AppKit from the bottom.
            let gap = 10 - BarView.margin
            origin = NSPoint(x: target.midX - size.width / 2, y: screen.frame.maxY - target.maxY - size.height - gap)
        } else if state != .done {
            // Apple's window has closed. Only the "Filled" message may outlive it.
            orderOut(nil)
            return
        }
        let frame = NSRect(origin: origin, size: size)
        if isAppearing {
            enter(at: frame)
        } else if self.frame.size != size || (self.frame != frame && !isEntering) {
            setFrame(frame, display: true)
        }
    }

    /// Slides down from Apple's window with a small bounce, or just fades in if Reduce Motion is on.
    private func enter(at frame: NSRect) {
        let slides = !NSWorkspace.shared.accessibilityDisplayShouldReduceMotion
        isEntering = true
        alphaValue = 0
        setFrame(slides ? frame.offsetBy(dx: 0, dy: 22) : frame, display: true)
        orderFrontRegardless()
        NSAnimationContext.runAnimationGroup { context in
            context.duration = slides ? 0.4 : 0.2
            context.timingFunction = slides ? CAMediaTimingFunction(controlPoints: 0.34, 1.56, 0.64, 1)
                                            : CAMediaTimingFunction(name: .easeOut)
            animator().alphaValue = 1
            if slides { animator().setFrame(frame, display: true) }
        } completionHandler: { [weak self] in
            self?.isEntering = false
        }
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
