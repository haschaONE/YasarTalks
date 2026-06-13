import AppKit
import SwiftUI

/// Verwaltet das schwebende Flow-Bar-Panel. Das Panel stiehlt keinen Fokus,
/// damit das Auto-Einfuegen in die Ziel-App nicht unterbrochen wird.
@MainActor
final class FlowBarController {
    private var panel: NSPanel?
    private let appState: AppState

    init(appState: AppState) {
        self.appState = appState
    }

    func setVisible(_ visible: Bool) {
        if visible {
            show()
        } else {
            hide()
        }
    }

    private func show() {
        let panel = panel ?? makePanel()
        self.panel = panel
        reposition(panel)
        panel.orderFrontRegardless()
    }

    private func hide() {
        panel?.orderOut(nil)
    }

    private func makePanel() -> NSPanel {
        let hosting = NSHostingView(rootView: FlowBarView(appState: appState))

        let panel = NSPanel(
            contentRect: NSRect(x: 0, y: 0, width: 210, height: 60),
            styleMask: [.nonactivatingPanel, .borderless],
            backing: .buffered,
            defer: false
        )
        panel.isFloatingPanel = true
        panel.level = .statusBar
        panel.collectionBehavior = [.canJoinAllSpaces, .stationary, .ignoresCycle, .fullScreenAuxiliary]
        panel.backgroundColor = .clear
        panel.isOpaque = false
        panel.hasShadow = false
        panel.ignoresMouseEvents = true
        panel.hidesOnDeactivate = false
        panel.isReleasedWhenClosed = false
        panel.contentView = hosting
        return panel
    }

    /// Mittig am unteren Rand des Bildschirms mit dem Mauszeiger, ueber dem Dock.
    private func reposition(_ panel: NSPanel) {
        let screen = NSScreen.screens.first {
            NSMouseInRect(NSEvent.mouseLocation, $0.frame, false)
        } ?? NSScreen.main
        guard let screen else { return }

        panel.contentView?.layoutSubtreeIfNeeded()
        let fitting = panel.contentView?.fittingSize ?? .zero
        let size = (fitting.width > 20 && fitting.height > 20)
            ? fitting
            : NSSize(width: 210, height: 58)
        panel.setContentSize(size)

        let visible = screen.visibleFrame
        let x = visible.midX - size.width / 2
        let y = visible.minY + 28
        panel.setFrameOrigin(NSPoint(x: x, y: y))
    }
}
