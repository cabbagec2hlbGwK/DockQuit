# DockQuit
[![Build & Release](https://github.com/cabbagec2hlbGwK/DockQuit/actions/workflows/release.yml/badge.svg)](https://github.com/cabbagec2hlbGwK/DockQuit/actions/workflows/release.yml)

**DockQuit** is a native macOS status bar application that automatically quits apps running in the background with no open windows. It helps keep your Mac clean and performant by ensuring unused apps don't linger in the Dock.

## Features

-   **Status Bar Only**: Runs silently in the menu bar with no Dock icon.
-   **Battery Friendly**: Uses native macOS APIs (`AXUIElement`, `NSWorkspace`) for zero-overhead monitoring.
-   **Smart Timeout**: Automatically quits monitored apps after they have been windowless for a configurable time (default: 5 minutes).
-   **Allowlist**: Only monitors the apps you choose. Comes with a default list of common apps but is fully customizable.
-   **Launch at Login**: Integrates with macOS Login Items to start automatically.
-   **Safety Checks**: Includes race-condition protection to ensure apps aren't quit if you open a window just as the timer expires.

## Installation

### From Source

1.  Clone this repository.
2.  Build and install using `make`:
    ```bash
    make install
    ```
3.  Launch **DockQuit** from your `/Applications` folder.

## Usage

1.  Click the `☒` icon in the menu bar.
2.  Select **Settings…** to manage monitored apps.
3.  Click the `+` button to add new apps to monitor.
4.  Adjust the timeout slider to change how long apps can stay open without windows.

## License

MIT License. See [LICENSE](LICENSE) for details.

## Author

Created by Asher James.
