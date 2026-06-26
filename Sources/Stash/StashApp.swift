import SwiftUI

/// Entry point. Stash is a background menu-bar agent — it has no main window.
/// The `Settings` scene satisfies SwiftUI's "at least one Scene" rule without
/// showing anything at launch (the menu that opens it is hidden under LSUIElement).
/// All real UI lives in `AppDelegate` (status item + floating panel).
@main
struct StashApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) private var appDelegate

    var body: some Scene {
        Settings {
            EmptyView()
        }
    }
}
