import AppKit
import SwiftUI

/// The session detail card that slides out beside the menu bar popover.
/// It is a small borderless window attached to the popover, so it moves and closes with it.
@MainActor
final class DetailPanel {
    static let shared = DetailPanel()
    private var panel: NSPanel?

    func show(_ id: Session.ID, store: Store, beside popover: NSWindow, onClose: @escaping () -> Void) {
        let panel = self.panel ?? makePanel()
        self.panel = panel
        let host = NSHostingView(rootView: SessionDetailView(sessionID: id, onClose: onClose)
            .environment(store))
        panel.contentView = host
        let size = host.fittingSize

        // Prefer the right of the popover; use the left when the screen edge is too close.
        let gap: CGFloat = 8
        let screen = popover.screen?.visibleFrame ?? .infinite
        var x = popover.frame.maxX + gap
        if x + size.width > screen.maxX { x = popover.frame.minX - gap - size.width }
        x = min(max(x, screen.minX + gap), screen.maxX - size.width - gap)   // never past either screen edge
        let frame = NSRect(x: x, y: popover.frame.maxY - size.height, width: size.width, height: size.height)

        let wasVisible = panel.isVisible
        if panel.parent == nil { popover.addChildWindow(panel, ordered: .above) }
        if wasVisible {
            panel.setFrame(frame, display: true)
        } else {
            // Slide out from the popover's edge.
            let slideFrom = x > popover.frame.minX ? -16.0 : 16.0
            panel.setFrame(frame.offsetBy(dx: slideFrom, dy: 0), display: false)
            panel.alphaValue = 0
            panel.orderFront(nil)
            NSAnimationContext.runAnimationGroup { ctx in
                ctx.duration = 0.16
                panel.animator().setFrame(frame, display: true)
                panel.animator().alphaValue = 1
            }
        }
    }

    func hide() {
        guard let panel else { return }
        panel.parent?.removeChildWindow(panel)
        panel.orderOut(nil)
    }

    private func makePanel() -> NSPanel {
        let panel = KeyablePanel(contentRect: .zero, styleMask: [.borderless, .nonactivatingPanel],
                                 backing: .buffered, defer: false)
        panel.isOpaque = false
        panel.backgroundColor = .clear
        panel.hasShadow = true
        panel.becomesKeyOnlyIfNeeded = true   // buttons don't steal focus; text fields still can
        return panel
    }
}

/// Borderless panels can't take keyboard focus by default; the title and note fields need it.
private final class KeyablePanel: NSPanel {
    override var canBecomeKey: Bool { true }
}

/// Finds the NSWindow a SwiftUI view lives in (here: the menu bar popover).
struct WindowReader: NSViewRepresentable {
    let onWindow: (NSWindow) -> Void
    func makeNSView(context: Context) -> NSView { ReaderView(onWindow: onWindow) }
    func updateNSView(_ nsView: NSView, context: Context) {}

    private final class ReaderView: NSView {
        let onWindow: (NSWindow) -> Void
        init(onWindow: @escaping (NSWindow) -> Void) { self.onWindow = onWindow; super.init(frame: .zero) }
        required init?(coder: NSCoder) { fatalError() }
        override func viewDidMoveToWindow() { if let window { onWindow(window) } }
    }
}
