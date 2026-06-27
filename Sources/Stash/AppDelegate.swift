import AppKit
import SwiftUI
import Combine
import QuartzCore

/// Owns the menu-bar status item and the floating panel.
/// Left-click toggles the panel; right-click shows a small menu (Quit, Settings later).
@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate {

    private var statusItem: NSStatusItem!
    private var panel: ClipPanel!
    private var outsideClickMonitor: Any?
    private var cleanupTimer: Timer?
    private var screenshotBackdrop: NSWindow?
    private let hotKey = GlobalHotKey()
    private var cancellables = Set<AnyCancellable>()

    private let store = ClipStore()
    private let settings = SettingsStore()
    private lazy var monitor = ClipboardMonitor(store: store, settings: settings)

    func applicationDidFinishLaunching(_ notification: Notification) {
        // Background agent: no Dock icon. LSUIElement already does this; set it
        // explicitly too so it holds regardless of how the binary is launched.
        NSApp.setActivationPolicy(.accessory)

        panel = ClipPanel(store: store, settings: settings,
                          onClose: { [weak self] in self?.hidePanel() })
        // A self-initiated copy-back tells the monitor to ignore that change.
        store.suppressNextCapture = { [weak self] in self?.monitor.suppressNext() }
        monitor.start() // begin polling the clipboard
        startCleanup()  // 3-hour auto-clear (pins protected)

        // Global hotkey (default ⌘⇧V) toggles the panel; re-registers when changed.
        hotKey.onFire = { [weak self] in self?.togglePanel() }
        settings.$hotKey
            .sink { [weak self] in self?.hotKey.register($0) }
            .store(in: &cancellables)

        setupStatusItem()

        // Screenshot hook: a clean dark backdrop so the glass samples it (not the
        // live desktop) for marketing shots.
        if ProcessInfo.processInfo.environment["STASH_SCREENSHOT"] == "1", let screen = NSScreen.main {
            let backdrop = NSWindow(contentRect: screen.frame, styleMask: [.borderless],
                                    backing: .buffered, defer: false)
            backdrop.isOpaque = true
            backdrop.backgroundColor = NSColor(srgbRed: 0.055, green: 0.055, blue: 0.075, alpha: 1)
            backdrop.level = .normal
            backdrop.setFrame(screen.frame, display: true)
            backdrop.orderFrontRegardless()
            screenshotBackdrop = backdrop
        }

        // Debug hook for headless verification only (see build-app.sh / run).
        if ProcessInfo.processInfo.environment["STASH_SHOW_ON_LAUNCH"] == "1" {
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.4) { [weak self] in
                self?.showPanel()
            }
        }
        if ProcessInfo.processInfo.environment["STASH_SELFTEST"] == "1" {
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) { [weak self] in
                self?.runSelfTest()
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

        if NSWorkspace.shared.accessibilityDisplayShouldReduceMotion {
            panel.alphaValue = 1
            panel.makeKeyAndOrderFront(nil)
        } else {
            // Drops from under the icon: fade in + slide down into place.
            let destination = panel.frame.origin
            panel.alphaValue = 0
            panel.setFrameOrigin(NSPoint(x: destination.x, y: destination.y + 8))
            panel.makeKeyAndOrderFront(nil)
            NSAnimationContext.runAnimationGroup { ctx in
                ctx.duration = 0.24
                ctx.timingFunction = CAMediaTimingFunction(controlPoints: 0.32, 0.72, 0, 1)
                panel.animator().alphaValue = 1
                panel.animator().setFrameOrigin(destination)
            }
        }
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

    // MARK: 3-hour auto-clear

    private func startCleanup() {
        runCleanupIfEnabled()
        let timer = Timer(timeInterval: 300, repeats: true) { [weak self] _ in
            MainActor.assumeIsolated { self?.runCleanupIfEnabled() }
        }
        RunLoop.main.add(timer, forMode: .common)
        cleanupTimer = timer
    }

    private func runCleanupIfEnabled() {
        guard settings.autoClear else { return }
        let removed = store.runCleanup()
        if removed > 0 { NSLog("[Stash] auto-clear removed \(removed) clip(s) older than 3h") }
    }

    // MARK: Self-test (STASH_SELFTEST=1) — verifies store actions without UI gestures.

    private func runSelfTest() {
        func report(_ s: String) { NSLog("%@", "SELFTEST \(s)") }
        report("begin")
        let temp = CapturedClip(type: .text, content: "SELFTEST-TEMP",
                                sourceAppName: "selftest", sourceBundleID: nil,
                                contentHash: ClipboardMonitor.sha("SELFTEST-TEMP-\(UUID())"))
        store.insert(temp)
        guard let clip = store.clips.first else { report("FAIL no clip"); return }
        let startCount = store.clips.count

        store.copyToClipboard(clip)
        let pb = NSPasteboard.general.string(forType: .string) ?? ""
        report("copy:     pasteboard=\(pb)  [\(pb == "SELFTEST-TEMP" ? "PASS" : "FAIL")]")

        store.togglePin(clip)
        report("pin:      isPinned=\(clip.isPinned)  [\(clip.isPinned ? "PASS" : "FAIL")]")
        store.togglePin(clip)
        report("unpin:    isPinned=\(clip.isPinned)  [\(!clip.isPinned ? "PASS" : "FAIL")]")

        store.update(clip, content: "SELFTEST-EDITED")
        report("edit:     content=\(clip.content)  [\(clip.content == "SELFTEST-EDITED" ? "PASS" : "FAIL")]")

        // Verify the copy-back above did NOT create a duplicate clip (suppression).
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.0) { [weak self] in
            guard let self else { return }
            let suppressed = self.store.clips.count == startCount
            report("suppress: count \(startCount)->\(self.store.clips.count)  [\(suppressed ? "PASS" : "FAIL")]")

            self.store.delete(clip)
            let gone = !self.store.clips.contains { $0.id == clip.id }
            report("delete:   gone=\(gone)  [\(gone ? "PASS" : "FAIL")]")

            self.testCleanup(report)
            report("done")
        }
    }

    /// Inserts an old unpinned clip + an old pinned clip and verifies 3h cleanup
    /// removes only the unpinned one.
    private func testCleanup(_ report: (String) -> Void) {
        func makeOld(_ tag: String, pinned: Bool) -> Clip {
            store.insert(CapturedClip(type: .text, content: tag, sourceAppName: "selftest",
                                      sourceBundleID: nil, contentHash: ClipboardMonitor.sha("\(tag)-\(UUID())")))
            let clip = store.clips.first!
            clip.createdAt = Date().addingTimeInterval(-4 * 3600) // 4h ago
            if pinned { clip.isPinned = true }
            return clip
        }
        let oldUnpinned = makeOld("SELFTEST-OLD-UNPINNED", pinned: false)
        let oldPinned = makeOld("SELFTEST-OLD-PINNED", pinned: true)

        let removed = store.runCleanup()
        let unpinnedGone = !store.clips.contains { $0.id == oldUnpinned.id }
        let pinnedKept = store.clips.contains { $0.id == oldPinned.id }
        report("cleanup:  removed=\(removed) unpinnedGone=\(unpinnedGone) pinnedKept=\(pinnedKept)  [\(unpinnedGone && pinnedKept ? "PASS" : "FAIL")]")

        store.delete(oldPinned) // tidy up the survivor
    }
}
