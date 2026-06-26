# Stash — Build Tasks

Phased plan from the build prompt. Commit after each phase.

## Phase 1 — Scaffold ✅
- [x] SwiftPM package (macOS 14), agent app structure mirroring the spec layout
- [x] `LSUIElement` agent mode — no Dock icon, no window on launch
- [x] App Sandbox entitlement, ad-hoc signed
- [x] `NSStatusItem` with a template SF Symbol icon
- [x] Borderless non-activating floating `NSPanel` with glass chrome (empty state)
- [x] Left-click toggles panel under the icon; right-click → menu (Quit; Settings stub)
- [x] Dismiss on outside click
- [x] `build-app.sh` builds + bundles + signs + (optionally) launches

## Phase 2 — Capture
- [ ] `ClipboardMonitor` — `changeCount` polling (~0.4s)
- [ ] Concealed-type filtering (`org.nspasteboard.*`) + consecutive-dedupe
- [ ] `ClipType` enum + `ClipDetector` (URL / hex color / code heuristic)
- [ ] `Clip` @Model + `ClipStore` insert; images saved to sandbox container
- [ ] Print captured clips to verify

## Phase 3 — Panel UI
- [ ] `PanelView`: search + filter chips (live counts) + Pinned/Recent sections
- [ ] `ClipRow`: tile/thumbnail, 2-line preview, meta, hover pin
- [ ] Type detection rendering + color swatch + toast
- [ ] Match `stash-clipboard-preview.html` pixel-for-pixel

## Phase 4 — Interactions
- [ ] Click-to-copy + "Copied" toast
- [ ] Pin toggle, keyboard nav (↑↓ ⏎ ⌘P ⌫ / Esc)
- [ ] Context menu (Copy / Pin / Edit / Delete; Delete red; Edit hidden for images)
- [ ] Inline edit (⏎ save / Esc cancel)

## Phase 5 — Lifecycle
- [ ] SwiftData persistence across restarts
- [ ] 3-hour auto-clear (pins protected; unpin restarts the clock)
- [ ] Settings popover: ignore password fields, pause capture, auto-clear, launch-at-login
- [ ] Global hotkey (KeyboardShortcuts) recorder — default ⌘⇧V
- [ ] Launch-at-login via `SMAppService`

## Phase 6 — Polish & ship-prep
- [ ] App icon + status-bar template asset
- [ ] Onboarding/empty state, reduced-motion + keyboard-focus pass
- [ ] Upward nub on the panel
- [ ] Sandbox audit; Mac App Store Xcode target; archive build

## Out of v1 (TODO, do not build)
iCloud sync · snippets library · OCR · QR · quick-paste ⌘1–9 · color-format conversion · auto-paste
