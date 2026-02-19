import AppKit

/// Main entry point for the DockQuit application.
@main
struct DockQuitApp {
    static func main() {
        let app = NSApplication.shared
        let delegate = AppDelegate()
        app.delegate = delegate
        app.run()
    }
}
