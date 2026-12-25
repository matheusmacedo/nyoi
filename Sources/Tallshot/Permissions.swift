import AppKit
import ApplicationServices

@MainActor
enum Permissions {
    static func ensureScreenRecording() -> Bool {
        if CGPreflightScreenCaptureAccess() { return true }
        // Also adds Tallshot to the list in System Settings.
        CGRequestScreenCaptureAccess()
        explainUnlessFirstTime("askedScreenRecording", name: "Screen & System Audio Recording", pane: "Privacy_ScreenCapture")
        return false
    }

    static func ensureAccessibility() -> Bool {
        if AXIsProcessTrusted() { return true }
        let firstTime = !UserDefaults.standard.bool(forKey: "askedAccessibility")
        let prompt = kAXTrustedCheckOptionPrompt.takeUnretainedValue() as String
        _ = AXIsProcessTrustedWithOptions([prompt: firstTime] as CFDictionary)
        explainUnlessFirstTime("askedAccessibility", name: "Accessibility", pane: "Privacy_Accessibility")
        return false
    }

    /// macOS shows its own dialog the first time, so ours only appears on later tries.
    private static func explainUnlessFirstTime(_ askedKey: String, name: String, pane: String) {
        guard UserDefaults.standard.bool(forKey: askedKey) else {
            UserDefaults.standard.set(true, forKey: askedKey)
            return
        }
        NSApp.activate(ignoringOtherApps: true)
        let alert = NSAlert()
        alert.messageText = "Tallshot needs \(name) access"
        alert.informativeText = "Turn on Tallshot in System Settings, then quit and reopen it. If it's already on, turn it off and on again."
        alert.addButton(withTitle: "Open Settings")
        alert.addButton(withTitle: "Cancel")
        if alert.runModal() == .alertFirstButtonReturn,
           let url = URL(string: "x-apple.systempreferences:com.apple.preference.security?\(pane)") {
            NSWorkspace.shared.open(url)
        }
    }
}
