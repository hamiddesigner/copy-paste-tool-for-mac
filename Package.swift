// swift-tools-version: 5.9
import PackageDescription

// Stash — macOS menu-bar clipboard manager.
//
// This machine has Command Line Tools only (no full Xcode), so the app is built
// as a SwiftPM executable and wrapped into a signed .app bundle by build-app.sh.
// Package.swift opens directly in Xcode later for the Mac App Store target.
//
// No external dependencies: the global hotkey uses Carbon's RegisterEventHotKey
// directly (the spec named KeyboardShortcuts, but that package uses the #Preview
// macro, whose plugin ships only with full Xcode — absent here. Carbon is what
// KeyboardShortcuts wraps anyway: App-Store-safe, no Accessibility permission).
let package = Package(
    name: "Stash",
    platforms: [
        .macOS(.v14) // Sonoma
    ],
    targets: [
        .executableTarget(
            name: "Stash",
            path: "Sources/Stash"
        )
    ]
)
