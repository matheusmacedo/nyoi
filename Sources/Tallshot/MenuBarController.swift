import AppKit
import TallshotCore

@MainActor
final class MenuBarController: NSObject, NSMenuDelegate {
    struct Actions {
        var capture: (CaptureAction) -> Void
        var editShortcuts: () -> Void
        var chooseFolder: () -> Void
        var openFolder: () -> Void
    }

    private let statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
    private let actions: Actions
    private var captureItems: [CaptureAction: NSMenuItem] = [:]
    private var loginItem: NSMenuItem?

    init(actions: Actions) {
        self.actions = actions
        super.init()
        statusItem.button?.image = Self.menuBarIcon()
        let menu = NSMenu()
        menu.delegate = self
        for action in CaptureAction.allCases {
            let item = item(action.title, #selector(capture))
            item.representedObject = action.rawValue
            captureItems[action] = item
            menu.addItem(item)
        }
        menu.addItem(.separator())
        menu.addItem(item("Save To…", #selector(chooseFolder)))
        menu.addItem(item("Open Screenshots Folder", #selector(openFolder)))
        menu.addItem(.separator())
        menu.addItem(item("Shortcuts…", #selector(editShortcuts)))
        let login = item("Open at Login", #selector(toggleLogin))
        loginItem = login
        menu.addItem(login)
        menu.addItem(.separator())
        menu.addItem(NSMenuItem(title: "Quit Tallshot", action: #selector(NSApplication.terminate(_:)), keyEquivalent: "q"))
        statusItem.menu = menu
    }

    /// Key equivalents here are display hints. The real global shortcuts come from HotkeyManager.
    func showShortcut(_ shortcut: Shortcut, for action: CaptureAction) {
        captureItems[action]?.keyEquivalent = shortcut.key
        captureItems[action]?.keyEquivalentModifierMask = shortcut.modifierFlags
    }

    /// The login setting can also change in System Settings, so read it each time.
    func menuWillOpen(_ menu: NSMenu) {
        loginItem?.state = LoginItem.isOn ? .on : .off
    }

    /// The tallshot outline from the bundle, tinted by macOS for light and dark menu bars.
    private static func menuBarIcon() -> NSImage? {
        guard let icon = NSImage(named: "MenuBarIcon") else {
            return NSImage(systemSymbolName: "camera.viewfinder", accessibilityDescription: "Tallshot")
        }
        icon.isTemplate = true
        icon.accessibilityDescription = "Tallshot"
        return icon
    }

    private func item(_ title: String, _ action: Selector) -> NSMenuItem {
        let item = NSMenuItem(title: title, action: action, keyEquivalent: "")
        item.target = self
        return item
    }

    @objc private func capture(_ sender: NSMenuItem) {
        guard let raw = sender.representedObject as? String, let action = CaptureAction(rawValue: raw) else { return }
        actions.capture(action)
    }
    @objc private func editShortcuts() { actions.editShortcuts() }
    @objc private func chooseFolder() { actions.chooseFolder() }
    @objc private func openFolder() { actions.openFolder() }
    @objc private func toggleLogin() { LoginItem.toggle() }
}
