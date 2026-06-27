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

## Phase 2 — Capture ✅
- [x] `ClipboardMonitor` — `changeCount` polling (0.4s, `.common` runloop mode)
- [x] Concealed-type filtering (`org.nspasteboard.*`) + consecutive-dedupe
- [x] `ClipType` enum + `ClipDetector` (URL / hex+rgb color / code heuristic)
- [x] `Clip` + `ClipStore` insert; images saved to sandbox container
- [x] Verified all 6 types capture; dedupe + concealed-skip confirmed; survives restart
- [x] Live capture list in the panel (placeholder until Phase 3's full UI)

> **Persistence note:** spec calls for SwiftData `@Model`, but its macro plugin ships
> only with full Xcode (absent on this CLT-only Mac). `Clip`/`ClipStore` use a JSON
> store with a SwiftData-shaped API for now; swap to `@Model` at the Xcode/MAS stage.

## Phase 3 — Panel UI ✅
- [x] `PanelView`: search + gear, filter chips (live counts), Pinned/Recent sections
- [x] `ClipRow`: icon/color-swatch/image-thumbnail tile, 2-line preview, meta, hover pin
- [x] `FilterChips` + `ClipFilter`; `ToastView` (frosted pill, ready for Phase 4)
- [x] Empty/ready + no-results states; SF Symbols instead of preview's 📌/⌘ emoji
- [x] Matched `stash-clipboard-preview.html` (verified via screenshot)

> Deferred to Phase 6 polish: adaptive panel height (shrink-to-content under 380),
> code-language badge. Settings popover (gear) is Phase 5.

## Phase 4 — Interactions ✅
- [x] Click-to-copy + "Copied" toast; copy-back suppressed so it isn't re-captured
- [x] Pin toggle (button + ⌘P + menu); keyboard nav (↑↓ ⏎ ⌘P ⌫ / Esc)
- [x] Context menu (Copy / Pin / Edit / Delete; Delete red; Edit hidden for images)
- [x] Inline edit (⏎ save / Esc cancel); row selection highlight
- [x] Verified store actions via STASH_SELFTEST (copy/pin/edit/delete/suppress all PASS)

> Context menu uses the native macOS vibrant menu (right-click + two-finger). The
> preview's custom accent-hover menu skin can be layered in Phase 6 if wanted.

## Phase 5 — Lifecycle ✅
- [x] Persistence across restarts (JSON; SwiftData at the Xcode stage)
- [x] 3-hour auto-clear (pins protected; unpin restarts clock) — runs on launch + every 5m
- [x] Settings popover: ignore password fields, pause capture, auto-clear, launch-at-login
- [x] Global hotkey recorder — default ⌘⇧V (rebindable)
- [x] Launch-at-login via `SMAppService`
- [x] Verified cleanup via STASH_SELFTEST (removed unpinned, kept pinned); popover screenshot

> **Hotkey note:** spec named the KeyboardShortcuts package, but it uses the `#Preview`
> macro whose plugin ships only with full Xcode (absent under CLT). Implemented the
> hotkey natively with Carbon `RegisterEventHotKey` instead — no dependency, no
> Accessibility permission, App-Store-safe (it's what KeyboardShortcuts wraps).
> Launch-at-login defaults to the actual `SMAppService` status (off until enabled).

## Phase 6 — Polish & ship-prep ✅
- [x] App icon (accent squircle + clipboard-stack glyph) → `Stash.icns` in the bundle
- [x] Status-bar template icon (SF Symbol, adapts to light/dark)
- [x] Onboarding hint (shows the hotkey) in the ready state
- [x] Reduced-motion pass (gates row/panel/toast/settings animations + entrance)
- [x] Panel entrance animation (fade + slide-down, "drops from the icon")
- [x] Sandbox audit: App Sandbox on, signature valid, no Accessibility/private APIs
- [x] Release build clean; MAS prep documented in [MAS.md](MAS.md)
- [ ] Upward nub — deferred (needs icon-relative positioning; entrance covers the feel)
- [ ] Adaptive panel height — deferred (fixed 380 + scroll)

## Out of v1 (TODO, do not build)
iCloud sync · snippets library · OCR · QR · quick-paste ⌘1–9 · color-format conversion · auto-paste
