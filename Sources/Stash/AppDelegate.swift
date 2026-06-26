import AppKit
import SwiftUI

/// Owns the menu-bar status item and the floating panel.
/// Left-click toggles the panel; right-click shows a small menu (Quit, Settings later).
@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate {

    private var statusItem: NSStatusItem!
    private var panel: ClipPanel!
    private var outsideClickMonitor: Any?

    private let store = ClipStore()
    private lazy var monitor = ClipboardMonitor(store: store)

    func applicationDidFinishLaunching(_ notification: Notification) {
        // Background agent: no Dock icon. LSUIElement already does this; set it
        // explicitly too so it holds regardless of how the binary is launched.
        NSApp.setActivationPolicy(.accessory)

        panel = ClipPanel(store: store)
        monitor.start() // begin polling the clipboard

        setupStatusItem()

        // Debug hook for headless verification only (see build-app.sh / run).
        if ProcessInfo.processInfo.environment["STASH_SHOW_ON_LAUNCH"] == "1" {
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.4) { [weak self] in
                self?.showPanel()
            }
        }
    }

    // MARK: Status item

    private func setupStatusItem() {
        statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
        guard let button = statusItem.button else { return }

        let image = NSImage(systemSymbolName: "doc.on.clipboard",
                            accessibilityDescription: "Stash")
        image?.isTemplate = true // adapts to light/dark menu bar
        button.image = image
        button.imageScaling = .scaleProportionallyDown

        button.target = self
        button.action = #selector(statusItemClicked)
        button.sendAction(on: [.leftMouseUp, .rightMouseUp])
    }

    @objc private func statusItemClicked() {
        let event = NSApp.currentEvent
        if event?.type == .rightMouseUp ||
            event?.modifierFlags.contains(.control) == true {
            showContextMenu()
        } else {
            togglePanel()
        }
    }

    private func showContextMenu() {
        let menu = NSMenu()
        menu.addItem(withTitle: "Settings…", action: nil, keyEquivalent: ",") // wired in Phase 5
        menu.addItem(.separator())
        let quit = NSMenuItem(title: "Quit Stash",
                              action: #selector(NSApplication.terminate(_:)), keyEquivalent: "q")
        quit.target = NSApp
        menu.addItem(quit)

        statusItem.menu = menu
        statusItem.button?.performClick(nil) // pops the menu under the icon
        statusItem.menu = nil                // detach so left-click toggles next time
    }

    // MARK: Panel show / hide

    func togglePanel() {
        panel.isVisible ? hidePanel() : showPanel()
    }

    func showPanel() {
        positionPanelUnderStatusItem()
        panel.makeKeyAndOrderFront(nil)
        startOutsideClickMonitor()
    }

    func hidePanel() {
        stopOutsideClickMonitor()
        panel.orderOut(nil)
    }

    private func positionPanelUnderStatusItem() {
        guard let button = statusItem.button, let buttonWindow = button.window else { return }
        let buttonRect = buttonWindow.convertToScreen(button.convert(button.bounds, to: nil))
        let size = panel.frame.size
        let gap: CGFloat = 6 // small nub gap under the icon

        var x = buttonRect.midX - size.width / 2
        let y = buttonRect.minY - size.height - gap

        // Keep the panel on screen.
        if let screen = buttonWindow.screen ?? NSScreen.main {
            let visible = screen.visibleFrame
            x = min(max(x, visible.minX + 8), visible.maxX - size.width - 8)
        }
        panel.setFrameOrigin(NSPoint(x: x, y: y))
    }

    // MARK: Dismiss on outside click

    private func startOutsideClickMonitor() {
        stopOutsideClickMonitor()
        outsideClickMonitor = NSEvent.addGlobalMonitorForEvents(
            matching: [.leftMouseDown, .rightMouseDown]
        ) { [weak self] _ in
            self?.hidePanel()
        }
    }

    private func stopOutsideClickMonitor() {
        if let monitor = outsideClickMonitor {
            NSEvent.removeMonitor(monitor)
            outsideClickMonitor = nil
        }
    }
}
