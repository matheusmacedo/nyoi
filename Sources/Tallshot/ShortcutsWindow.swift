import AppKit
import TallshotCore

extension Shortcut {
    var modifierFlags: NSEvent.ModifierFlags {
        var flags: NSEvent.ModifierFlags = []
        if modifiers & Self.control != 0 { flags.insert(.control) }
        if modifiers & Self.option != 0 { flags.insert(.option) }
        if modifiers & Self.shift != 0 { flags.insert(.shift) }
        if modifiers & Self.command != 0 { flags.insert(.command) }
        return flags
    }

    init(event: NSEvent) {
        var modifiers: UInt32 = 0
        if event.modifierFlags.contains(.control) { modifiers |= Self.control }
        if event.modifierFlags.contains(.option) { modifiers |= Self.option }
        if event.modifierFlags.contains(.shift) { modifiers |= Self.shift }
        if event.modifierFlags.contains(.command) { modifiers |= Self.command }
        self.init(keyCode: UInt32(event.keyCode), modifiers: modifiers, key: event.characters(byApplyingModifiers: []) ?? "")
    }
}

/// One row per capture. Click a shortcut, then press the new keys.
@MainActor
final class ShortcutsWindow: NSObject, NSWindowDelegate {
    private let settings: SettingsStore
    /// Registers what's in settings and returns the captures macOS refused.
    private let apply: () -> [CaptureAction]
    /// Lets go of the current shortcuts, so pressing one while recording doesn't start a capture.
    private let suspend: () -> Void
    private var buttons: [CaptureAction: NSButton] = [:]
    private var recording: CaptureAction?
    private var monitor: Any?
    private let message = NSTextField(wrappingLabelWithString: "")
    private lazy var window = makeWindow()
    private static let hint = "Click a shortcut, then press the new keys. Esc cancels. If another app uses the same keys, both may respond."

    init(settings: SettingsStore, apply: @escaping () -> [CaptureAction], suspend: @escaping () -> Void) {
        self.settings = settings
        self.apply = apply
        self.suspend = suspend
    }

    func show() {
        refresh()
        message.stringValue = Self.hint
        NSApp.activate(ignoringOtherApps: true)
        if !window.isVisible { window.center() }
        window.makeKeyAndOrderFront(nil)
    }

    private func makeWindow() -> NSWindow {
        let rows = CaptureAction.allCases.map { action -> [NSView] in
            let button = NSButton(title: "", target: self, action: #selector(record))
            button.bezelStyle = .rounded
            button.tag = CaptureAction.allCases.firstIndex(of: action)!
            button.setAccessibilityLabel("Shortcut for \(action.title)")
            button.widthAnchor.constraint(equalToConstant: 140).isActive = true
            buttons[action] = button
            return [NSTextField(labelWithString: action.title), button]
        }
        let grid = NSGridView(views: rows)
        grid.rowSpacing = 10
        grid.columnSpacing = 20
        grid.rowAlignment = .firstBaseline
        for index in 0 ..< grid.numberOfRows { grid.row(at: index).height = 24 }

        message.font = .systemFont(ofSize: NSFont.smallSystemFontSize)
        message.textColor = .secondaryLabelColor
        message.preferredMaxLayoutWidth = 320
        // Room for three lines, so the window doesn't shift as the message changes.
        message.heightAnchor.constraint(equalToConstant: 44).isActive = true
        let reset = NSButton(title: "Reset to Defaults", target: self, action: #selector(resetAll))
        reset.bezelStyle = .rounded

        let stack = NSStackView(views: [grid, message, reset])
        stack.orientation = .vertical
        stack.alignment = .leading
        stack.spacing = 14
        stack.edgeInsets = NSEdgeInsets(top: 20, left: 20, bottom: 20, right: 20)
        stack.widthAnchor.constraint(equalToConstant: 360).isActive = true

        let window = NSWindow(contentRect: .zero, styleMask: [.titled, .closable], backing: .buffered, defer: false)
        window.title = "Tallshot Shortcuts"
        window.isReleasedWhenClosed = false
        window.delegate = self
        let content = NSView()
        stack.translatesAutoresizingMaskIntoConstraints = false
        content.addSubview(stack)
        NSLayoutConstraint.activate([
            stack.topAnchor.constraint(equalTo: content.topAnchor),
            stack.bottomAnchor.constraint(equalTo: content.bottomAnchor),
            stack.leadingAnchor.constraint(equalTo: content.leadingAnchor),
            stack.trailingAnchor.constraint(equalTo: content.trailingAnchor),
        ])
        window.contentView = content
        window.setContentSize(content.fittingSize)
        return window
    }

    private func refresh() {
        _ = window
        for (action, button) in buttons {
            button.title = action == recording ? "Press keys…" : settings.shortcut(for: action).display
        }
    }

    @objc private func record(_ sender: NSButton) {
        stopRecording()
        suspend()
        recording = CaptureAction.allCases[sender.tag]
        message.stringValue = Self.hint
        refresh()
        monitor = NSEvent.addLocalMonitorForEvents(matching: .keyDown) { [weak self] event in
            self?.pressed(event)
            return nil
        }
    }

    private func pressed(_ event: NSEvent) {
        guard let action = recording else { return }
        if event.keyCode == 53 { stopRecording(); return }
        let shortcut = Shortcut(event: event)
        if !shortcut.isUsable {
            message.stringValue = "Include Control or Command."
        } else if let other = settings.action(using: shortcut, besides: action) {
            message.stringValue = "\(shortcut.display) is already used for \(other.title)."
        } else if HotkeyManager.isUsedByMacOS(shortcut) {
            message.stringValue = "macOS already uses \(shortcut.display). Pick another, or turn it off in System Settings > Keyboard > Keyboard Shortcuts."
        } else {
            let old = settings.shortcut(for: action)
            settings.setShortcut(shortcut, for: action)
            if stopRecording().contains(action) {
                settings.setShortcut(old, for: action)
                _ = apply()
                refresh()
                message.stringValue = "macOS wouldn't accept \(shortcut.display), so \(old.display) stays."
            } else {
                message.stringValue = Self.hint
            }
        }
    }

    @discardableResult
    private func stopRecording() -> [CaptureAction] {
        guard recording != nil else { return [] }
        recording = nil
        if let monitor { NSEvent.removeMonitor(monitor) }
        monitor = nil
        let refused = apply()
        refresh()
        return refused
    }

    @objc private func resetAll() {
        stopRecording()
        CaptureAction.allCases.forEach { settings.setShortcut(nil, for: $0) }
        _ = apply()
        refresh()
        message.stringValue = Self.hint
    }

    func windowDidResignKey(_ notification: Notification) { stopRecording() }
    func windowWillClose(_ notification: Notification) { stopRecording() }
}
