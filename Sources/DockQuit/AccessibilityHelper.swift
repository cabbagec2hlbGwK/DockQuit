import Foundation
import AppKit

/// Helpers for checking and prompting Accessibility permission.
enum AccessibilityHelper {

    /// Returns `true` if the app is trusted for Accessibility.
    /// Uses the options variant to bypass macOS per-process cache, ensuring
    /// fresh results after the user grants permission in System Settings.
    static var isTrusted: Bool {
        // Passing nil (no prompt) still bypasses the cache unlike the bare AXIsProcessTrusted()
        let options = [kAXTrustedCheckOptionPrompt.takeUnretainedValue(): false] as CFDictionary
        return AXIsProcessTrustedWithOptions(options)
    }

    /// Checks if accessibility is trusted. If not, prompts the user and optionally
    /// opens System Settings.
    @discardableResult
    static func ensureAccessibility(prompt: Bool = true) -> Bool {
        if isTrusted { return true }

        if prompt {
            // This call will show the system prompt asking to grant Accessibility
            let options = [kAXTrustedCheckOptionPrompt.takeUnretainedValue(): true] as CFDictionary
            AXIsProcessTrustedWithOptions(options)
        }

        return false
    }

    /// Open System Settings directly to the Accessibility pane.
    static func openAccessibilitySettings() {
        if let url = URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_Accessibility") {
            NSWorkspace.shared.open(url)
        }
    }
}
