import AppKit

/// Application delegate that sets up the status bar and starts monitoring.
final class AppDelegate: NSObject, NSApplicationDelegate {
    private var statusBarController: StatusBarController!
    private var accessibilityPollTimer: Timer?

    func applicationDidFinishLaunching(_ notification: Notification) {
        // Hide from Dock
        NSApp.setActivationPolicy(.accessory)

        // Set up status bar
        statusBarController = StatusBarController()

        // Check permission and either start monitoring immediately,
        // or start polling until the user grants it.
        if AccessibilityHelper.isTrusted {
            MonitorEngine.shared.start()
        } else {
            // Prompt once so the system dialog / Settings opens
            AccessibilityHelper.ensureAccessibility(prompt: true)
            // Poll every 2 s — as soon as permission is granted, start monitoring
            startAccessibilityPolling()
        }
    }

    private func startAccessibilityPolling() {
        accessibilityPollTimer = Timer.scheduledTimer(withTimeInterval: 2.0, repeats: true) { [weak self] timer in
            if AccessibilityHelper.isTrusted {
                timer.invalidate()
                self?.accessibilityPollTimer = nil
                MonitorEngine.shared.start()
                print("[DockQuit] Accessibility granted — monitoring started.")
            }
        }
        RunLoop.current.add(accessibilityPollTimer!, forMode: .common)
    }

    func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool {
        return false
    }
}

