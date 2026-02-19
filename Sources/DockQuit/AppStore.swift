import Foundation
import AppKit
import Combine
import ServiceManagement


/// Runtime status of a monitored app shown in the UI.
struct AppStatus {
    enum State: String {
        case notRunning = "Not Running"
        case hasWindows = "Has Windows"
        case windowless = "Windowless"
        case quitting = "Quitting…"
    }
    let state: State
    let timeRemaining: TimeInterval? // seconds until quit, nil if not applicable
}

/// Observable store that manages the list of monitored apps and runtime tracking state.
final class AppStore: ObservableObject {
    static let shared = AppStore()

    private let userDefaultsKey = "monitoredApps"
    private let timeoutKey = "timeoutMinutes"
    private let launchAtLoginKey = "launchAtLogin"

    /// Apps the user has chosen to monitor.
    @Published var monitoredApps: [AppEntry] = [] {
        didSet { persist() }
    }

    /// Timeout in minutes before a windowless app is quit.
    @Published var timeoutMinutes: Int = 5 {
        didSet { UserDefaults.standard.set(timeoutMinutes, forKey: timeoutKey) }
    }

    /// Whether the app should launch at login.
    @Published var launchAtLogin: Bool = false {
        didSet {
            UserDefaults.standard.set(launchAtLogin, forKey: launchAtLoginKey)
            updateLoginItem()
        }
    }

    /// Runtime state: timestamps when apps were first seen windowless.
    /// Key = bundle identifier, Value = Date first seen windowless.
    var windowlessTimestamps: [String: Date] = [:]

    /// Runtime state: current status of each tracked app for display.
    @Published var appStatuses: [String: AppStatus] = [:]

    private init() {
        load()
    }

    // MARK: - Persistence

    private func persist() {
        guard let data = try? JSONEncoder().encode(monitoredApps) else { return }
        UserDefaults.standard.set(data, forKey: userDefaultsKey)
    }

    private func load() {
        timeoutMinutes = UserDefaults.standard.object(forKey: timeoutKey) as? Int ?? 5
        launchAtLogin = UserDefaults.standard.bool(forKey: launchAtLoginKey)

        if let data = UserDefaults.standard.data(forKey: userDefaultsKey),
           let apps = try? JSONDecoder().decode([AppEntry].self, from: data) {
            monitoredApps = apps
        } else {
            // First launch — seed with the default list from the original script
            monitoredApps = Self.defaultApps
        }
    }

    // MARK: - App Management

    func addApp(_ app: AppEntry) {
        guard !monitoredApps.contains(where: { $0.bundleIdentifier == app.bundleIdentifier }) else { return }
        monitoredApps.append(app)
    }

    func removeApp(_ app: AppEntry) {
        monitoredApps.removeAll { $0.bundleIdentifier == app.bundleIdentifier }
        windowlessTimestamps.removeValue(forKey: app.bundleIdentifier)
        appStatuses.removeValue(forKey: app.bundleIdentifier)
    }

    func removeApps(at offsets: IndexSet) {
        let appsToRemove = offsets.map { monitoredApps[$0] }
        for app in appsToRemove {
            windowlessTimestamps.removeValue(forKey: app.bundleIdentifier)
            appStatuses.removeValue(forKey: app.bundleIdentifier)
        }
        monitoredApps.remove(atOffsets: offsets)
    }

    // MARK: - Launch at Login

    private func updateLoginItem() {
        if #available(macOS 13.0, *) {
            do {
                if launchAtLogin {
                    try SMAppService.mainApp.register()
                } else {
                    try SMAppService.mainApp.unregister()
                }
            } catch {
                print("Failed to update login item: \(error)")
            }
        }
    }

    // MARK: - Default Apps (from original script)

    static let defaultApps: [AppEntry] = {
        let appNames: [(String, String)] = [
            // (Display Name, Bundle Identifier)
            ("Books", "com.apple.iBooksX"),
            ("Calculator", "com.apple.calculator"),
            ("Calendar", "com.apple.iCal"),
            ("Chess", "com.apple.Chess"),
            ("Contacts", "com.apple.AddressBook"),
            ("Dictionary", "com.apple.Dictionary"),
            ("FaceTime", "com.apple.FaceTime"),
            ("Freeform", "com.apple.freeform"),
            ("Home", "com.apple.Home"),
            ("Image Capture", "com.apple.Image_Capture"),
            ("Journal", "com.apple.journal"),
            ("Mail", "com.apple.mail"),
            ("Maps", "com.apple.Maps"),
            ("Messages", "com.apple.MobileSMS"),
            ("Music", "com.apple.Music"),
            ("News", "com.apple.news"),
            ("Notes", "com.apple.Notes"),
            ("Photo Booth", "com.apple.PhotoBooth"),
            ("Photos", "com.apple.Photos"),
            ("Podcasts", "com.apple.podcasts"),
            ("Preview", "com.apple.Preview"),
            ("QuickTime Player", "com.apple.QuickTimePlayerX"),
            ("Stickies", "com.apple.Stickies"),
            ("Stocks", "com.apple.stocks"),
            ("TV", "com.apple.TV"),
            ("TextEdit", "com.apple.TextEdit"),
            ("Voice Memos", "com.apple.VoiceMemos"),
            ("Weather", "com.apple.weather"),
            ("Safari", "com.apple.Safari"),
            ("Android Studio", "com.google.android.studio"),
            ("DuckDuckGo", "com.duckduckgo.macos.browser"),
            ("Firefox", "org.mozilla.firefox"),
            ("Google Chrome", "com.google.Chrome"),
            ("Microsoft Excel", "com.microsoft.Excel"),
            ("Microsoft OneNote", "com.microsoft.onenote.mac"),
            ("Microsoft Outlook", "com.microsoft.Outlook"),
            ("Microsoft PowerPoint", "com.microsoft.Powerpoint"),
            ("Microsoft Word", "com.microsoft.Word"),
            ("Steam", "com.valvesoftware.steam"),
            ("Sublime Text", "com.sublimetext.4"),
            ("Visual Studio Code", "com.microsoft.VSCode"),
            ("VLC", "org.videolan.vlc"),
            ("WhatsApp", "net.whatsapp.WhatsApp")
        ]
        return appNames.map { AppEntry(bundleIdentifier: $1, displayName: $0) }
    }()
}
