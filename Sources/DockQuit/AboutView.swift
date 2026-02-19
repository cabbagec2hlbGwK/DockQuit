import SwiftUI

/// A clean, modern "About" window showing app info, author, and license.
struct AboutView: View {
    @Environment(\.openURL) var openURL
    
    private var appVersion: String {
        Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "1.0"
    }

    private var buildNumber: String {
        Bundle.main.infoDictionary?["CFBundleVersion"] as? String ?? "1"
    }

    var body: some View {
        VStack(spacing: 20) {
            // App Icon
            if let icon = NSApp.applicationIconImage {
                Image(nsImage: icon)
                    .resizable()
                    .frame(width: 80, height: 80)
            } else {
                Image(systemName: "xmark.app.fill")
                    .resizable()
                    .frame(width: 80, height: 80)
                    .foregroundStyle(.primary)
            }

            VStack(spacing: 6) {
                Text("DockQuit")
                    .font(.largeTitle)
                    .fontWeight(.bold)

                Text("Version \(appVersion) (\(buildNumber))")
                    .font(.body)
                    .foregroundStyle(.secondary)
            }

            Divider()
                .frame(width: 200)

            VStack(spacing: 4) {
                Text("Created by Asher James")
                    .font(.headline)
                
                Text("Copyright © 2026 Asher James")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            VStack(spacing: 12) {
                Link("View Source Code (GitHub)", destination: URL(string: "https://github.com/asherjames/DockQuit")!)
                    .font(.body)

                Button("View License") {
                    // Open the LICENSE file if available, or just show a sheet
                    openLicense()
                }
                .buttonStyle(.link)
                .font(.caption)
            }
        }
        .padding(30)
        .frame(width: 350)
        .background(.ultraThinMaterial)
    }

    private func openLicense() {
        // Ideally we would open the local LICENSE file if bundled,
        // but for simplicity we can open a web link or show an alert.
        // Since we don't have a web link yet, let's open the local repo if possible.
        // For a production app, this would be a text view in a sheet.
        // Let's just open the GitHub license page as a placeholder.
        if let url = URL(string: "https://github.com/asherjames/DockQuit/blob/main/LICENSE") {
            openURL(url)
        }
    }
}
