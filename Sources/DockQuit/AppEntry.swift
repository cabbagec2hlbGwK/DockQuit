import Foundation
import AppKit

/// Represents a single app that DockQuit monitors.
struct AppEntry: Codable, Identifiable, Hashable {
    /// The app's bundle identifier (e.g., "com.apple.TextEdit")
    let bundleIdentifier: String
    /// Display name shown in the UI
    let displayName: String

    var id: String { bundleIdentifier }

    /// Retrieve the app icon from the bundle on disk.
    var icon: NSImage {
        if let url = NSWorkspace.shared.urlForApplication(withBundleIdentifier: bundleIdentifier) {
            return NSWorkspace.shared.icon(forFile: url.path)
        }
        return NSWorkspace.shared.icon(for: .applicationBundle)
    }
}
