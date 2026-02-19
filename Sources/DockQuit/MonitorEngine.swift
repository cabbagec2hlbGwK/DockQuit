import Foundation
import AppKit

/// Core monitoring engine that periodically checks monitored apps and quits
/// those that have been running without windows for longer than the timeout.
final class MonitorEngine {
    static let shared = MonitorEngine()

    private var timer: Timer?
    private let store = AppStore.shared
    private let checkInterval: TimeInterval = 60 // seconds

    private(set) var isMonitoring = false

    private init() {}

    // MARK: - Start / Stop

    func start() {
        guard !isMonitoring else { return }
        isMonitoring = true

        // Run immediately, then schedule
        performCheck()

        timer = Timer.scheduledTimer(withTimeInterval: checkInterval, repeats: true) { [weak self] _ in
            self?.performCheck()
        }
        RunLoop.current.add(timer!, forMode: .common)
    }

    func stop() {
        timer?.invalidate()
        timer = nil
        isMonitoring = false
    }

    func toggle() {
        if isMonitoring {
            stop()
        } else {
            start()
        }
    }

    // MARK: - Core Logic

    func performCheck() {
        let runningApps = NSWorkspace.shared.runningApplications
        let now = Date()

        // Build a lookup of running apps by bundle ID
        let runningByBundleID: [String: NSRunningApplication] = {
            var dict: [String: NSRunningApplication] = [:]
            for app in runningApps where app.activationPolicy == .regular {
                if let bid = app.bundleIdentifier {
                    dict[bid] = app
                }
            }
            return dict
        }()

        var appsToQuit: [(AppEntry, NSRunningApplication)] = []

        for entry in store.monitoredApps {
            let bid = entry.bundleIdentifier

            guard let runningApp = runningByBundleID[bid] else {
                // App is not running
                store.windowlessTimestamps.removeValue(forKey: bid)
                DispatchQueue.main.async {
                    self.store.appStatuses[bid] = AppStore.AppStatus(
                        state: .notRunning, timeRemaining: nil
                    )
                }
                continue
            }

            let windowCount = windowCount(for: runningApp)

            if windowCount == 0 {
                // No windows — start or continue timing
                if store.windowlessTimestamps[bid] == nil {
                    store.windowlessTimestamps[bid] = now
                }

                let elapsed = now.timeIntervalSince(store.windowlessTimestamps[bid]!)
                let timeoutSeconds = TimeInterval(store.timeoutMinutes * 60)
                let remaining = timeoutSeconds - elapsed

                if remaining <= 0 {
                    appsToQuit.append((entry, runningApp))
                    DispatchQueue.main.async {
                        self.store.appStatuses[bid] = AppStore.AppStatus(
                            state: .quitting, timeRemaining: 0
                        )
                    }
                } else {
                    DispatchQueue.main.async {
                        self.store.appStatuses[bid] = AppStore.AppStatus(
                            state: .windowless, timeRemaining: remaining
                        )
                    }
                }
            } else {
                // Has windows — clear tracking
                store.windowlessTimestamps.removeValue(forKey: bid)
                DispatchQueue.main.async {
                    self.store.appStatuses[bid] = AppStore.AppStatus(
                        state: .hasWindows, timeRemaining: nil
                    )
                }
            }
        }

        // Quit apps that exceeded the timeout
        for (entry, runningApp) in appsToQuit {
            // Safety check: verify window count one last time before quitting
            // to prevent race conditions (e.g. user just opened a window)
            let lastSecondWindowCount = windowCount(for: runningApp)
            if lastSecondWindowCount != 0 {
                print("[DockQuit] Aborted quit of '\(entry.displayName)' - windows detected")
                // Reset tracking for this app so it doesn't get quit next tick
                store.windowlessTimestamps.removeValue(forKey: entry.bundleIdentifier)
                DispatchQueue.main.async {
                    self.store.appStatuses[entry.bundleIdentifier] = AppStore.AppStatus(
                        state: .hasWindows, timeRemaining: nil
                    )
                }
                continue
            }

            let success = runningApp.terminate()
            if success {
                store.windowlessTimestamps.removeValue(forKey: entry.bundleIdentifier)
                print("[DockQuit] Quit '\(entry.displayName)'")
            } else {
                // Try force terminate as fallback
                runningApp.forceTerminate()
                store.windowlessTimestamps.removeValue(forKey: entry.bundleIdentifier)
                print("[DockQuit] Force-quit '\(entry.displayName)'")
            }
        }
    }

    // MARK: - Window Counting via Accessibility API

    /// Count the number of windows for a running application using AXUIElement.
    private func windowCount(for app: NSRunningApplication) -> Int {
        let axApp = AXUIElementCreateApplication(app.processIdentifier)

        var windowList: CFTypeRef?
        let result = AXUIElementCopyAttributeValue(axApp, kAXWindowsAttribute as CFString, &windowList)

        guard result == .success, let windows = windowList as? [AXUIElement] else {
            return -1 // Could not query — treat as unknown
        }

        // Count only non-minimized windows
        var visibleCount = 0
        for window in windows {
            var minimized: CFTypeRef?
            let minResult = AXUIElementCopyAttributeValue(window, kAXMinimizedAttribute as CFString, &minimized)

            if minResult == .success, let isMinimized = minimized as? Bool, isMinimized {
                continue // Skip minimized windows
            }

            // Also skip windows with empty or no title (often hidden system windows)
            var titleRef: CFTypeRef?
            let titleResult = AXUIElementCopyAttributeValue(window, kAXTitleAttribute as CFString, &titleRef)
            if titleResult == .success, let title = titleRef as? String, title.isEmpty {
                continue
            }

            visibleCount += 1
        }

        return visibleCount
    }
}
