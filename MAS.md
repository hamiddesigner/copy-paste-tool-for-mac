# Shipping Stash to the Mac App Store

Stash is built here as a **SwiftPM executable wrapped into a signed `.app`** because
this machine has **Command Line Tools only** (no full Xcode). Everything works and
runs sandboxed today. This doc is the checklist for the final App Store submission,
which **requires full Xcode** (for the archive/signing pipeline and the macro plugins).

## 1. Open in Xcode

Xcode opens the package directly — no conversion needed:

```
File ▸ Open… ▸ select the Stash folder (Package.swift)
```

For a submittable build you'll want a real **app target** (not just the SPM
executable) so Xcode manages the bundle, entitlements, icon set and signing:

1. New project ▸ macOS ▸ App ("Stash", bundle id `com.hamiddesignstudio.stash`,
   SwiftUI, min macOS 14).
2. Add the existing `Sources/Stash/**` files to the target (drag the folders in).
3. Set **Info.plist**: `LSUIElement = YES`, copyright, version.
4. Add **Assets.xcassets ▸ AppIcon** and drop in `Icon/icon_1024.png` (Xcode
   generates the sizes; the bundled `Stash.icns` is the same art).
5. Signing & Capabilities ▸ **App Sandbox** (already in `Stash.entitlements`).
6. Team = your Apple Developer account; Automatically manage signing.

## 2. Two pragmatic swaps to undo (optional — both work as-is)

These were swapped only because their **macro plugins ship with Xcode, not CLT**.
Under Xcode they compile, so you *may* switch back to the spec's originals:

| Area | Built here (CLT-safe) | Spec original (Xcode) | Worth swapping? |
|---|---|---|---|
| Persistence | `Clip` = `Codable` + JSON (`ClipStore`) | SwiftData `@Model` | Optional. JSON is fine for this data size; SwiftData adds migrations/iCloud later. |
| Global hotkey | Carbon `RegisterEventHotKey` + `HotKeyRecorder` | `KeyboardShortcuts` pkg | Optional. Carbon is what the package wraps; current impl is complete. |

If swapping persistence: make `Clip` a `@Model` (drop `Codable`/JSON load+save in
`ClipStore`, use `ModelContainer`/`ModelContext`). The `ClipStore` API
(`clips`, `insert`, `copyToClipboard`, `togglePin`, `delete`, `update`, `runCleanup`)
stays identical, so call sites don't change.

## 3. Entitlements (already correct)

`Stash.entitlements` → App Sandbox on. Nothing else needed:
- Clipboard read/write — no entitlement.
- Global hotkey (Carbon) — no Accessibility permission.
- Image storage — inside the sandbox container.
- Launch at login — `SMAppService.mainApp` (no helper target on macOS 13+).
- No network, no notifications → simpler review.

## 4. Archive & submit

```
Product ▸ Archive ▸ Distribute App ▸ App Store Connect
```

Verify before upload: no Dock icon (LSUIElement), capture/search/pin/edit/delete,
3-hour auto-clear keeps pins, hotkey toggles the panel, settings persist.

## 5. Known deferrals (small, intentional)

- **Panel nub** (the upward triangle under the status item): omitted — correct
  alignment needs icon-relative positioning wiring; the fade+slide entrance covers
  the "drops from the icon" feel. Easy to add later.
- **Adaptive panel height** (shrink-to-content under 380): fixed 380 with scroll.
- **Custom context-menu skin**: uses the native macOS vibrant menu.
- **v2 (explicitly out of v1):** iCloud sync, snippets, OCR, QR, quick-paste ⌘1–9,
  color-format conversion, auto-paste (needs Accessibility — opt-in later).
