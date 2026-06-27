# Stash

A macOS menu-bar clipboard manager. Runs silently as a background agent, records
what you copy (text, links, colors, code, images, files), and lets you re-copy,
pin, edit, search and delete clips from a glossy glass panel. Destined for the
Mac App Store.

Visual source of truth: [`stash-clipboard-preview.html`](stash-clipboard-preview.html).

## Build & run

This machine has **Command Line Tools only** (no full Xcode), so the app is built
as a SwiftPM executable and wrapped into a signed `.app` bundle:

```bash
./build-app.sh debug run     # build + bundle + launch
./build-app.sh release       # release build, no launch
```

The app appears as a clipboard icon in the menu bar — **no Dock icon**. Click the
icon to toggle the panel; right-click for the menu. Quit from the right-click menu.

> **Mac App Store:** `Package.swift` opens directly in Xcode (File ▸ Open). The
> dedicated app target + signing/provisioning for submission is documented in
> [MAS.md](MAS.md). App icon art lives in [Icon/icon_1024.png](Icon/icon_1024.png).

## Stack

- Swift + SwiftUI, AppKit where needed (`NSStatusItem`, `NSPanel`, `NSVisualEffectView`)
- macOS 14+ · SwiftData for persistence · App Sandbox ON
- Bundle id `com.hamiddesignstudio.stash`

See [`TASKS.md`](TASKS.md) for the phased build plan.
