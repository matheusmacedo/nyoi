import Testing
@testable import TallshotCore

struct ShortcutTests {
    @Test func needsControlOrCommand() {
        #expect(!Shortcut(keyCode: 0, modifiers: Shortcut.shift | Shortcut.option, key: "a").isUsable)
        #expect(Shortcut(keyCode: 0, modifiers: Shortcut.command, key: "a").isUsable)
    }

    @Test func showsKeysTheWayMenusDo() {
        #expect(Shortcut(keyCode: 0, modifiers: Shortcut.command | Shortcut.option, key: "a").display == "⌥⌘A")
        #expect(Shortcut(keyCode: 96, modifiers: Shortcut.control, key: "\u{F708}").display == "⌃F5")
    }

    @Test func matchesMacOSShortcuts() {
        // Values as CopySymbolicHotKeys reports them: ⌃F2 carries the fn bit, ⌃fn-A does too.
        let f2 = Shortcut(keyCode: 120, modifiers: Shortcut.control, key: "\u{F705}")
        #expect(f2.matchesSystem(keyCode: 120, modifiers: 135_168))
        let a = Shortcut(keyCode: 0, modifiers: Shortcut.control, key: "a")
        #expect(!a.matchesSystem(keyCode: 0, modifiers: 135_168))
        #expect(a.matchesSystem(keyCode: 0, modifiers: 4096))
    }
}
