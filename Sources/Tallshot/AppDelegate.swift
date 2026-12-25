import AppKit
import TallshotCore

@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate {
    private var menuBar: MenuBarController?
    private var coordinator: CaptureCoordinator?
    private let hotkeys = HotkeyManager()
    private let settings = SettingsStore(
        defaults: .standard,
        defaultFolder: FileManager.default.homeDirectoryForCurrentUser.appendingPathComponent("Desktop")
    )
    private lazy var shortcutsWindow = ShortcutsWindow(
        settings: settings,
        apply: { [weak self] in self?.applyShortcuts() ?? [] },
        suspend: { [weak self] in self?.hotkeys.unregisterAll() }
    )

    func applicationDidFinishLaunching(_ notification: Notification) {
        let settings = self.settings
        let coordinator = CaptureCoordinator(output: Output(folder: { settings.saveFolder }))
        self.coordinator = coordinator

        let menuBar = MenuBarController(actions: .init(
            capture: { coordinator.capture($0) },
            editShortcuts: { [weak self] in self?.shortcutsWindow.show() },
            chooseFolder: { [weak self] in self?.chooseFolder() },
            openFolder: { NSWorkspace.shared.open(settings.saveFolder) }
        ))
        self.menuBar = menuBar

        let refused = applyShortcuts()
        let clashes = CaptureAction.allCases.map(settings.shortcut).filter(HotkeyManager.isUsedByMacOS)
        let unusable = refused.map(settings.shortcut) + clashes
        if !unusable.isEmpty {
            let list = unusable.map(\.display).joined(separator: ", ")
            Toast.show("\(list) may not work because macOS uses it. Change it under Shortcuts… in the Tallshot menu.")
        }
    }

    /// Returns the captures whose shortcut macOS refused.
    private func applyShortcuts() -> [CaptureAction] {
        hotkeys.unregisterAll()
        return CaptureAction.allCases.filter { action in
            let shortcut = settings.shortcut(for: action)
            menuBar?.showShortcut(shortcut, for: action)
            return !hotkeys.register(shortcut) { [weak self] in self?.coordinator?.capture(action) }
        }
    }

    private func chooseFolder() {
        let panel = NSOpenPanel()
        panel.canChooseDirectories = true
        panel.canChooseFiles = false
        panel.canCreateDirectories = true
        panel.directoryURL = settings.saveFolder
        panel.prompt = "Save Here"
        NSApp.activate(ignoringOtherApps: true)
        if panel.runModal() == .OK, let url = panel.url {
            settings.saveFolder = url
        }
    }
}
