public enum CaptureAction: String, CaseIterable, Sendable {
    case area, screen, scrolling

    public var title: String {
        switch self {
        case .area: "Capture Area or Window"
        case .screen: "Capture Screen"
        case .scrolling: "Capture Scrolling"
        }
    }

    public var defaultShortcut: Shortcut {
        let modifiers = Shortcut.control | Shortcut.shift
        return switch self {
        case .area: Shortcut(keyCode: 18, modifiers: modifiers, key: "1")
        case .screen: Shortcut(keyCode: 19, modifiers: modifiers, key: "2")
        case .scrolling: Shortcut(keyCode: 20, modifiers: modifiers, key: "3")
        }
    }
}

/// A global shortcut. Modifiers use Carbon's bits, which is what RegisterEventHotKey takes.
public struct Shortcut: Codable, Equatable, Sendable {
    public static let command: UInt32 = 1 << 8
    public static let shift: UInt32 = 1 << 9
    public static let option: UInt32 = 1 << 11
    public static let control: UInt32 = 1 << 12
    /// Only appears in the list of macOS shortcuts. Function and arrow keys always carry it there.
    static let fn: UInt32 = 1 << 17

    public let keyCode: UInt32
    public let modifiers: UInt32
    /// What the key types without modifiers. Menus take this as their key equivalent.
    public let key: String

    public init(keyCode: UInt32, modifiers: UInt32, key: String) {
        self.keyCode = keyCode
        self.modifiers = modifiers
        self.key = key
    }

    public func isSameKeys(as other: Shortcut) -> Bool {
        keyCode == other.keyCode && modifiers == other.modifiers
    }

    /// Without Control or Command, a global shortcut would swallow ordinary typing.
    public var isUsable: Bool { modifiers & (Self.control | Self.command) != 0 && !key.isEmpty }

    /// Whether an enabled macOS shortcut with these raw values uses the same keys.
    public func matchesSystem(keyCode: UInt32, modifiers: UInt32) -> Bool {
        let plain = isFunctionKey ? modifiers & ~Self.fn : modifiers
        return self.keyCode == keyCode && self.modifiers == plain
    }

    /// AppKit gives function and arrow keys characters in this private range.
    private var isFunctionKey: Bool {
        key.unicodeScalars.first.map { (0xF700 ... 0xF8FF).contains($0.value) } ?? false
    }

    public var display: String {
        var text = ""
        if modifiers & Self.control != 0 { text += "⌃" }
        if modifiers & Self.option != 0 { text += "⌥" }
        if modifiers & Self.shift != 0 { text += "⇧" }
        if modifiers & Self.command != 0 { text += "⌘" }
        return text + keyName
    }

    private var keyName: String {
        guard let value = key.unicodeScalars.first?.value else { return "?" }
        return switch value {
        case 0x20: "Space"
        case 0x0D, 0x03: "↩"
        case 0x09: "⇥"
        case 0x7F, 0x08: "⌫"
        case 0xF700: "↑"
        case 0xF701: "↓"
        case 0xF702: "←"
        case 0xF703: "→"
        case 0xF704 ... 0xF726: "F\(value - 0xF703)"
        case 0xF728: "⌦"
        case 0xF729: "Home"
        case 0xF72B: "End"
        case 0xF72C: "Page Up"
        case 0xF72D: "Page Down"
        default: key.uppercased()
        }
    }
}
