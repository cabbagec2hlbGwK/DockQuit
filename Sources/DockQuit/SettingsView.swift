import SwiftUI
import AppKit

/// Main settings view showing the list of monitored apps and configuration options.
struct SettingsView: View {
    @ObservedObject var store = AppStore.shared
    @State private var showingAppPicker = false
    @State private var searchText = ""

    private var filteredApps: [AppEntry] {
        if searchText.isEmpty {
            return store.monitoredApps
        }
        return store.monitoredApps.filter {
            $0.displayName.localizedCaseInsensitiveContains(searchText)
        }
    }

    var body: some View {
        VStack(spacing: 0) {
            // Header
            header

            Divider()

            // App list
            appList

            Divider()

            // Footer with settings
            footer
        }
        .frame(width: 480, height: 560)
        .background(.ultraThinMaterial)
        .sheet(isPresented: $showingAppPicker) {
            AppPickerView(store: store)
        }
    }

    // MARK: - Header

    private var header: some View {
        HStack {
            VStack(alignment: .leading, spacing: 2) {
                Text("DockQuit")
                    .font(.title2)
                    .fontWeight(.bold)

                Text("Auto-quit windowless apps")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            Spacer()

            Button {
                showingAppPicker = true
            } label: {
                Label("Add App", systemImage: "plus.circle.fill")
            }
            .controlSize(.large)
            .buttonStyle(.borderedProminent)
            .tint(.accentColor)
        }
        .padding()
    }

    // MARK: - App List

    private var appList: some View {
        Group {
            if store.monitoredApps.isEmpty {
                emptyState
            } else {
                List {
                    ForEach(filteredApps) { app in
                        appRow(app)
                    }
                    .onDelete { offsets in
                        // Map filtered offsets back to the original array
                        let appsToRemove = offsets.map { filteredApps[$0] }
                        for app in appsToRemove {
                            store.removeApp(app)
                        }
                    }
                }
                .listStyle(.inset(alternatesRowBackgrounds: true))
                .searchable(text: $searchText, prompt: "Filter apps…")
            }
        }
    }

    private var emptyState: some View {
        VStack(spacing: 12) {
            Spacer()
            Image(systemName: "app.dashed")
                .font(.system(size: 40))
                .foregroundStyle(.tertiary)
            Text("No apps monitored")
                .font(.headline)
                .foregroundStyle(.secondary)
            Text("Click \"Add App\" to start monitoring apps.")
                .font(.caption)
                .foregroundStyle(.tertiary)
            Spacer()
        }
        .frame(maxWidth: .infinity)
    }

    private func appRow(_ app: AppEntry) -> some View {
        HStack(spacing: 12) {
            // App icon
            Image(nsImage: app.icon)
                .resizable()
                .frame(width: 32, height: 32)
                .cornerRadius(6)

            // App name and status
            VStack(alignment: .leading, spacing: 2) {
                Text(app.displayName)
                    .font(.body)
                    .fontWeight(.medium)

                statusLabel(for: app)
            }

            Spacer()

            // Remove button
            Button {
                store.removeApp(app)
            } label: {
                Image(systemName: "xmark.circle.fill")
                    .foregroundStyle(.secondary)
                    .font(.title3)
            }
            .buttonStyle(.plain)
            .help("Remove from monitoring")
        }
        .padding(.vertical, 4)
    }

    @ViewBuilder
    private func statusLabel(for app: AppEntry) -> some View {
        if let status = store.appStatuses[app.bundleIdentifier] {
            HStack(spacing: 4) {
                Circle()
                    .fill(statusColor(status.state))
                    .frame(width: 6, height: 6)

                switch status.state {
                case .notRunning:
                    Text("Not Running")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                case .hasWindows:
                    Text("Running — Has Windows")
                        .font(.caption)
                        .foregroundStyle(.green)
                case .windowless:
                    if let remaining = status.timeRemaining {
                        let minutes = Int(remaining) / 60
                        let seconds = Int(remaining) % 60
                        Text("Windowless — \(minutes)m \(seconds)s to quit")
                            .font(.caption)
                            .foregroundStyle(.orange)
                    } else {
                        Text("Windowless")
                            .font(.caption)
                            .foregroundStyle(.orange)
                    }
                case .quitting:
                    Text("Quitting…")
                        .font(.caption)
                        .foregroundStyle(.red)
                }
            }
        } else {
            Text("Idle")
                .font(.caption)
                .foregroundStyle(.tertiary)
        }
    }

    private func statusColor(_ state: AppStore.AppStatus.State) -> Color {
        switch state {
        case .notRunning: return .gray
        case .hasWindows: return .green
        case .windowless: return .orange
        case .quitting: return .red
        }
    }

    // MARK: - Footer

    private var footer: some View {
        VStack(spacing: 12) {
            HStack {
                Text("Quit after")
                    .font(.body)

                Stepper(value: $store.timeoutMinutes, in: 1...60) {
                    Text("\(store.timeoutMinutes) min")
                        .font(.body)
                        .monospacedDigit()
                        .frame(width: 50, alignment: .trailing)
                }

                Spacer()

                Toggle("Launch at Login", isOn: $store.launchAtLogin)
                    .toggleStyle(.switch)
                    .controlSize(.small)
            }

            // Accessibility status
            HStack {
                if AccessibilityHelper.isTrusted {
                    Label("Accessibility: Granted", systemImage: "checkmark.shield.fill")
                        .font(.caption)
                        .foregroundStyle(.green)
                } else {
                    Label("Accessibility: Required", systemImage: "exclamationmark.shield.fill")
                        .font(.caption)
                        .foregroundStyle(.orange)

                    Button("Grant Access") {
                        AccessibilityHelper.ensureAccessibility()
                    }
                    .controlSize(.small)
                    .buttonStyle(.bordered)
                }

                Spacer()

                Text("\(store.monitoredApps.count) apps monitored")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }
        .padding()
    }
}
