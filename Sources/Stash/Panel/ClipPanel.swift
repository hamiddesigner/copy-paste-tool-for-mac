import AppKit
import SwiftUI

/// Borderless, non-activating floating panel that drops from under the status item.
/// Hosts `PanelView`. Non-activating so the user's frontmost app keeps focus, but
/// can still become key so the search field (Phase 3) and keyboard nav work.
final class ClipPanel: NSPanel {

    init(store: ClipStore, settings: SettingsStore, onClose: @escaping () -> Void) {
        super.init(
            contentRect: NSRect(x: 0, y: 0, width: Theme.panelWidth, height: Theme.panelMaxHeight),
            styleMask: [.nonactivatingPanel, .borderless, .fullSizeContentView],
            backing: .buffered,
            defer: false
        )

        isFloatingPanel = true
        level = .floating
        hidesOnDeactivate = false
        animationBehavior = .utilityWindow
        collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .transient]

        // Transparent window so the rounded, clipped SwiftUI content defines the shape.
        isOpaque = false
        backgroundColor = .clear
        hasShadow = true

        titleVisibility = .hidden
        titlebarAppearsTransparent = true
        isMovableByWindowBackground = false

        let hosting = NSHostingView(rootView: PanelView(store: store, settings: settings, onClose: onClose))
        hosting.wantsLayer = true
        hosting.layer?.backgroundColor = .clear
        contentView = hosting
    }

    override var canBecomeKey: Bool { true }
    override var canBecomeMain: Bool { false }
}
