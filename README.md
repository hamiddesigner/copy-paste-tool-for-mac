<div align="center">

<img src="docs/icon.png" width="118" alt="Stash icon" />

# Stash — a Copy & Paste Tool for Mac

**A glossy clipboard manager for macOS.** It lives in your menu bar, remembers everything
you copy — text, links, colors, code, images, files — and lets you search, pin, edit and
re-paste any of it from a beautiful glass panel. Private by design: nothing ever leaves your Mac.

<img src="docs/panel.png" width="620" alt="Stash panel" />

</div>

---

## ✨ Features

- **Remembers everything you copy** — text, links, hex colors, code, images and files, each auto-detected and shown with the right icon, thumbnail or color swatch.
- **Glass panel** — a native, vibrant menu-bar panel; open it with a click or a global hotkey (**⌘⇧V**, rebindable).
- **Search & filter** — fuzzy search plus one-tap chips: All · Pinned · Text · Links · Images · Colors · Code · Files (with live counts).
- **Pin what matters** — pinned clips stay forever; everything else auto-clears after 3 hours.
- **Click to re-copy** — click any clip to put it back on the clipboard, then ⌘V to paste.
- **Edit, delete, keyboard-drive it** — inline edit, right-click/two-finger menu, and full keyboard control.
- **Private** — no network, no account, no telemetry. Password-manager content is never recorded, and there's a one-tap incognito “Pause capture”.

<div align="center">
<img src="docs/settings.png" width="520" alt="Stash settings" />
</div>

---

## 📥 Install

### Option A — Download the app

1. Go to the [**Releases**](../../releases) page and download `Stash.zip` from the latest release.
2. Unzip it and drag **Stash.app** into your **Applications** folder.
3. **First launch:** because the app isn't notarized (that needs a paid Apple account), macOS will warn the first time. Either:
   - **Right-click** Stash.app → **Open** → **Open**, or
   - run this once in Terminal: `xattr -dr com.apple.quarantine /Applications/Stash.app`
4. Stash appears in your **menu bar** (top-right). There's no Dock icon — that's intentional.

### Option B — Build it yourself (always works, no warnings)

Requires macOS 14+ and Apple's Command Line Tools (`xcode-select --install`).

```bash
git clone https://github.com/hamiddesigner/copy-paste-tool-for-mac.git
cd copy-paste-tool-for-mac
./build-app.sh release run     # builds, then launches Stash
```

To install it permanently: `cp -R build/Stash.app /Applications/`.

---

## 🚀 How to use

1. **Find it** — after launching, look at the **right side of your menu bar** for the clipboard icon.
2. **Open the panel** — click the icon, or press **⌘⇧V** from anywhere.
3. **Copy things normally** (⌘C) — each copy appears at the top of the panel.
4. **Search / filter** — type in the search box, or tap a chip (Links, Images, Colors…).
5. **Re-use a clip** — **click it** to copy it back, then **⌘V** in any app to paste.
6. **Pin** — hover a row and click the pin (or press ⌘P) to keep it forever.
7. **Edit / delete** — **right-click** (or two-finger tap) a clip for Copy · Pin · Edit · Delete.
8. **Settings** — click the **gear** to toggle privacy options, auto-clear, launch-at-login, and set your hotkey.

### Keyboard shortcuts

| Key | Action |
|---|---|
| **⌘⇧V** | Open / close the panel (global) |
| **↑ ↓** | Move selection |
| **⏎** | Copy the selected clip |
| **⌘P** | Pin / unpin |
| **⌫** | Delete |
| **/** | Jump to search |
| **Esc** | Close |

---

## 🔒 Privacy

Stash is built to be trustworthy:

- **Stays on your Mac** — no network calls, no accounts, no analytics. App Sandbox is on.
- **Skips passwords** — clipboard items marked private by password managers (1Password, etc.) are never recorded.
- **Auto-forgets** — unpinned clips are deleted after 3 hours; pinned clips you keep until you unpin them.
- **Incognito** — flip **Pause capture** in settings to stop recording temporarily.

Your clipboard history lives only in the app's private sandbox folder on your Mac.

---

## 🛠️ How it's built

Swift + SwiftUI with AppKit where it counts (`NSStatusItem`, a borderless `NSPanel`,
`NSVisualEffectView` vibrancy, `NSPasteboard` polling). **Zero third-party dependencies.**
The global hotkey uses Carbon (no Accessibility permission needed). Persistence is a small
JSON store in the sandbox container.

> Want to ship it to the Mac App Store? That needs a paid Apple Developer account. The repo
> is set up for it — see [`MAS.md`](MAS.md) and [`SHIPPING-CI.md`](SHIPPING-CI.md).

---

## License

[MIT](LICENSE) © Hamid Ali
