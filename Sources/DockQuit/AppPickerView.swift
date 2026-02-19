import SwiftUI
import AppKit

/// View for browsing and selecting installed applications to add to the monitor list.
struct AppPickerView: View {
    @ObservedObject var store: AppStore
    @Environment(\.dismiss) private var dismiss
    @State private var searchText = ""
    @State private var installedApps: [AppEntry] = []

    private var filteredApps: [AppEntry] {
        let unmonitored = installedApps.filter { installed in
            !store.monitoredApps.contains(where: { $0.bundleIdentifier == installed.bundleIdentifier })
        }

        if searchText.isEmpty {
            return unmonitored
        }
        return unmonitored.filter {
            $0.displayName.localizedCaseInsensitiveContains(searchText)
        }
    }

    var body: some View {
        VStack(spacing: 0) {
            // Header
            HStack {
                Text("Add Application")
                    .font(.title3)
                    .fontWeight(.semibold)

                Spacer()

                Button("Done") {
                    dismiss()
                }
                .keyboardShortcut(.cancelAction)
            }
            .padding()

            Divider()

            // Search + list
            List {
                ForEach(Array(filteredApps.enumerated()), id: \.element.bundleIdentifier) { _, app in
                    AppPickerRow(app: app) {
                        store.addApp(app)
                    }
                }
            }
            .listStyle(.inset(alternatesRowBackgrounds: true))
            .searchable(text: $searchText, prompt: "Search applications…")
        }
        .frame(width: 420, height: 480)
        .onAppear {
            loadInstalledApps()
        }
    }

    // MARK: - Load Installed Apps

    private func loadInstalledApps() {
        var apps: [AppEntry] = []
        var seenBundleIDs = Set<String>()
        let fileManager = FileManager.default

        let searchDirs = [
            "/Applications",
            "/System/Applications",
            "/System/Applications/Utilities",
            NSHomeDirectory() + "/Applications"
        ]

        for dir in searchDirs {
            guard let contents = try? fileManager.contentsOfDirectory(
                at: URL(fileURLWithPath: dir),
                includingPropertiesForKeys: nil,
                options: [.skipsHiddenFiles]
            ) else { continue }

            for url in contents where url.pathExtension == "app" {
                guard let bundle = Bundle(url: url),
                      let bundleID = bundle.bundleIdentifier,
                      !seenBundleIDs.contains(bundleID) else { continue }

                seenBundleIDs.insert(bundleID)

                let name = bundle.object(forInfoDictionaryKey: "CFBundleDisplayName") as? String
                    ?? bundle.object(forInfoDictionaryKey: "CFBundleName") as? String
                    ?? url.deletingPathExtension().lastPathComponent

                apps.append(AppEntry(bundleIdentifier: bundleID, displayName: name))
            }
        }

        installedApps = apps.sorted {
            $0.displayName.localizedCaseInsensitiveCompare($1.displayName) == .orderedAscending
        }
    }
}

/// Extracted row view to avoid SwiftUI type inference issues with NSImage in closures.
private struct AppPickerRow: View {
    let app: AppEntry
    let onAdd: () -> Void

    var body: some View {
        HStack(spacing: 12) {
            Image(nsImage: app.icon)
                .resizable()
                .frame(width: 28, height: 28)
                .cornerRadius(5)

            Text(app.displayName)
                .font(.body)

            Spacer()

            Button(action: onAdd) {
                Image(systemName: "plus.circle")
                    .font(.title3)
                    .foregroundStyle(Color.accentColor)
            }
            .buttonStyle(.plain)
            .help("Add to monitoring")
        }
        .padding(.vertical, 2)
    }
}
