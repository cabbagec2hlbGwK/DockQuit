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
        if isMonitoring { stop() } else { start() }
    }

    // MARK: - Core Logic

    func performCheck() {
        let runningByBundleID = buildRunningAppsLookup()
        let now = Date()
        var appsToQuit: [(AppEntry, NSRunningApplication)] = []

        for entry in store.monitoredApps {
            if let app = evaluate(entry: entry, runningByBundleID: runningByBundleID, now: now) {
                appsToQuit.append(app)
            }
        }
        quitApps(appsToQuit)
    }

    // MARK: - Helpers

    private func buildRunningAppsLookup() -> [String: NSRunningApplication] {
        var dict: [String: NSRunningApplication] = [:]
        for app in NSWorkspace.shared.runningApplications where app.activationPolicy == .regular {
            if let bid = app.bundleIdentifier { dict[bid] = app }
        }
        return dict
    }

    // swiftlint:disable:next cyclomatic_complexity
    private func evaluate(
        entry: AppEntry,
        runningByBundleID: [String: NSRunningApplication],
        now: Date
    ) -> (AppEntry, NSRunningApplication)? {
        let bid = entry.bundleIdentifier

        guard let runningApp = runningByBundleID[bid] else {
            store.windowlessTimestamps.removeValue(forKey: bid)
            setStatus(.init(state: .notRunning, timeRemaining: nil), for: bid)
            return nil
        }

        let windows = windowCount(for: runningApp)

        if windows == 0 {
            if store.windowlessTimestamps[bid] == nil {
                store.windowlessTimestamps[bid] = now
            }
            let elapsed = now.timeIntervalSince(store.windowlessTimestamps[bid]!)
            let timeout = TimeInterval(store.timeoutMinutes * 60)
            let remaining = timeout - elapsed

            if remaining <= 0 {
                setStatus(.init(state: .quitting, timeRemaining: 0), for: bid)
                return (entry, runningApp)
            } else {
                setStatus(.init(state: .windowless, timeRemaining: remaining), for: bid)
            }
        } else {
            store.windowlessTimestamps.removeValue(forKey: bid)
            setStatus(.init(state: .hasWindows, timeRemaining: nil), for: bid)
        }
        return nil
    }

    private func quitApps(_ apps: [(AppEntry, NSRunningApplication)]) {
        for (entry, runningApp) in apps {
            let bid = entry.bundleIdentifier
            // Safety check: re-verify before quitting to prevent race conditions
            guard windowCount(for: runningApp) == 0 else {
                print("[DockQuit] Aborted quit of '\(entry.displayName)' — windows detected")
                store.windowlessTimestamps.removeValue(forKey: bid)
                setStatus(.init(state: .hasWindows, timeRemaining: nil), for: bid)
                continue
            }
            if runningApp.terminate() {
                print("[DockQuit] Quit '\(entry.displayName)'")
            } else {
                runningApp.forceTerminate()
                print("[DockQuit] Force-quit '\(entry.displayName)'")
            }
            store.windowlessTimestamps.removeValue(forKey: bid)
        }
    }

    private func setStatus(_ status: AppStatus, for bundleID: String) {
        DispatchQueue.main.async {
            self.store.appStatuses[bundleID] = status
        }
    }

    // MARK: - Window Counting via Accessibility API

    /// Count the number of visible (non-minimized) windows for a running application.
    private func windowCount(for app: NSRunningApplication) -> Int {
        let axApp = AXUIElementCreateApplication(app.processIdentifier)

        var windowList: CFTypeRef?
        let result = AXUIElementCopyAttributeValue(axApp, kAXWindowsAttribute as CFString, &windowList)

        guard result == .success, let windows = windowList as? [AXUIElement] else {
            return -1 // Could not query — treat as unknown
        }

        var visibleCount = 0
        for window in windows {
            var minimized: CFTypeRef?
            let minResult = AXUIElementCopyAttributeValue(window, kAXMinimizedAttribute as CFString, &minimized)
            if minResult == .success, let isMinimized = minimized as? Bool, isMinimized { continue }

            var titleRef: CFTypeRef?
            let titleResult = AXUIElementCopyAttributeValue(window, kAXTitleAttribute as CFString, &titleRef)
            if titleResult == .success, let title = titleRef as? String, title.isEmpty { continue }

            visibleCount += 1
        }
        return visibleCount
    }
}
