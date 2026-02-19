import AppKit
import SwiftUI

/// Manages the NSStatusItem (menu bar icon) and its dropdown menu.
final class StatusBarController: NSObject {
    private var statusItem: NSStatusItem!
    private var menu: NSMenu!
    private var monitoringMenuItem: NSMenuItem!
    private var trackingMenuItem: NSMenuItem!
    private var settingsWindow: NSWindow?
    private var aboutWindow: NSWindow?

    override init() {
        super.init()
        setupStatusItem()
        setupMenu()
    }

    // MARK: - Setup

    private func setupStatusItem() {
        statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)

        if let button = statusItem.button {
            // Load "MenuBarIcon.png" from the main bundle (Resources)
            if let image = NSImage(named: "MenuBarIcon") {
                image.size = NSSize(width: 18, height: 18)
                image.isTemplate = true // Adapts to light/dark mode
                button.image = image
            } else {
                // Fallback to system symbol if image missing
                button.image = NSImage(systemSymbolName: "xmark.app", accessibilityDescription: "DockQuit")
                button.image?.size = NSSize(width: 18, height: 18)
                button.image?.isTemplate = true
            }
        }
    }

    private func setupMenu() {
        menu = NSMenu()
        menu.delegate = self

        // Settings
        let settingsItem = NSMenuItem(title: "Settings…", action: #selector(openSettings), keyEquivalent: ",")
        settingsItem.target = self
        menu.addItem(settingsItem)

        // About
        let aboutItem = NSMenuItem(title: "About DockQuit", action: #selector(openAbout), keyEquivalent: "")
        aboutItem.target = self
        menu.addItem(aboutItem)

        menu.addItem(.separator())

        // Monitoring toggle
        monitoringMenuItem = NSMenuItem(
            title: "Monitoring: Active",
            action: #selector(toggleMonitoring),
            keyEquivalent: ""
        )
        monitoringMenuItem.target = self
        menu.addItem(monitoringMenuItem)

        // Tracking info
        let count = AppStore.shared.monitoredApps.count
        trackingMenuItem = NSMenuItem(title: "\(count) apps monitored", action: nil, keyEquivalent: "")
        trackingMenuItem.isEnabled = false
        menu.addItem(trackingMenuItem)

        menu.addItem(.separator())

        // Check Now
        let checkNowItem = NSMenuItem(title: "Check Now", action: #selector(checkNow), keyEquivalent: "r")
        checkNowItem.target = self
        menu.addItem(checkNowItem)

        menu.addItem(.separator())

        // Quit
        let quitItem = NSMenuItem(title: "Quit DockQuit", action: #selector(quitApp), keyEquivalent: "q")
        quitItem.target = self
        menu.addItem(quitItem)

        statusItem.menu = menu
    }

    // MARK: - Actions

    @objc private func openSettings() {
        if let window = settingsWindow {
            window.makeKeyAndOrderFront(nil)
            NSApp.activate(ignoringOtherApps: true)
            return
        }

        let settingsView = SettingsView()
        let hostingView = NSHostingView(rootView: settingsView)

        let window = NSWindow(
            contentRect: NSRect(x: 0, y: 0, width: 480, height: 560),
            styleMask: [.titled, .closable, .miniaturizable],
            backing: .buffered,
            defer: false
        )
        window.title = "DockQuit Settings"
        window.contentView = hostingView
        window.center()
        window.isReleasedWhenClosed = false
        window.delegate = self
        window.makeKeyAndOrderFront(nil)

        NSApp.activate(ignoringOtherApps: true)
        settingsWindow = window
    }

    @objc private func openAbout() {
        if let window = aboutWindow {
            window.makeKeyAndOrderFront(nil)
            NSApp.activate(ignoringOtherApps: true)
            return
        }

        let aboutView = AboutView()
        let hostingView = NSHostingView(rootView: aboutView)

        let window = NSWindow(
            contentRect: NSRect(x: 0, y: 0, width: 350, height: 400),
            styleMask: [.titled, .closable],
            backing: .buffered,
            defer: false
        )
        // No title bar needed for this style usually, or standard
        window.title = "About DockQuit"
        window.contentView = hostingView
        window.center()
        window.isReleasedWhenClosed = false
        window.delegate = self
        window.makeKeyAndOrderFront(nil)

        NSApp.activate(ignoringOtherApps: true)
        aboutWindow = window
    }

    @objc private func toggleMonitoring() {
        MonitorEngine.shared.toggle()
        updateMenuItems()
    }

    @objc private func checkNow() {
        MonitorEngine.shared.performCheck()
    }

    @objc private func quitApp() {
        NSApp.terminate(nil)
    }

    private func updateMenuItems() {
        let isActive = MonitorEngine.shared.isMonitoring
        monitoringMenuItem.title = isActive ? "Monitoring: Active ✓" : "Monitoring: Paused"
        trackingMenuItem.title = "\(AppStore.shared.monitoredApps.count) apps monitored"
    }
}

// MARK: - NSMenuDelegate

extension StatusBarController: NSMenuDelegate {
    func menuWillOpen(_ menu: NSMenu) {
        updateMenuItems()
    }
}

// MARK: - NSWindowDelegate

extension StatusBarController: NSWindowDelegate {
    func windowWillClose(_ notification: Notification) {
        guard let window = notification.object as? NSWindow else { return }
        if window === settingsWindow {
            settingsWindow = nil
        } else if window === aboutWindow {
            aboutWindow = nil
        }
    }
}
