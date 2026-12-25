import AppKit

/// A short message near the bottom of the screen that goes away by itself.
@MainActor
enum Toast {
    private static var current: NSPanel?

    static func show(_ message: String) {
        current?.close()
        let label = NSTextField(wrappingLabelWithString: message)
        label.textColor = .white
        label.alignment = .center
        label.preferredMaxLayoutWidth = 380
        let text = label.fittingSize
        label.frame = NSRect(x: 16, y: 12, width: text.width, height: text.height)

        let panel = NSPanel(contentRect: NSRect(x: 0, y: 0, width: text.width + 32, height: text.height + 24),
                            styleMask: [.borderless, .nonactivatingPanel], backing: .buffered, defer: false)
        panel.level = .statusBar
        panel.isOpaque = false
        panel.hidesOnDeactivate = false
        panel.ignoresMouseEvents = true
        panel.isReleasedWhenClosed = false
        panel.backgroundColor = NSColor.black.withAlphaComponent(0.8)
        panel.contentView?.addSubview(label)
        let screen = NSScreen.screens.first { $0.frame.contains(NSEvent.mouseLocation) } ?? NSScreen.main
        if let frame = screen?.visibleFrame {
            panel.setFrameOrigin(NSPoint(x: frame.midX - panel.frame.width / 2, y: frame.minY + 40))
        }
        panel.orderFrontRegardless()
        current = panel
        Task {
            try? await Task.sleep(for: .seconds(6))
            panel.close()
            if current === panel { current = nil }
        }
    }
}
