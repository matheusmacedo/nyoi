import Foundation

public final class SettingsStore {
    private static let saveFolderKey = "saveFolder"
    private let defaults: UserDefaults
    private let defaultFolder: URL
    private let fileManager: FileManager

    public init(defaults: UserDefaults, defaultFolder: URL, fileManager: FileManager = .default) {
        self.defaults = defaults
        self.defaultFolder = defaultFolder
        self.fileManager = fileManager
    }

    /// Falls back to the default when the saved folder was deleted or its drive is unplugged.
    public var saveFolder: URL {
        get {
            guard let path = defaults.string(forKey: Self.saveFolderKey) else { return defaultFolder }
            var isDirectory: ObjCBool = false
            guard fileManager.fileExists(atPath: path, isDirectory: &isDirectory), isDirectory.boolValue else {
                return defaultFolder
            }
            return URL(fileURLWithPath: path, isDirectory: true)
        }
        set { defaults.set(newValue.path, forKey: Self.saveFolderKey) }
    }

    public func shortcut(for action: CaptureAction) -> Shortcut {
        guard let data = defaults.data(forKey: Self.key(action)),
              let saved = try? JSONDecoder().decode(Shortcut.self, from: data) else { return action.defaultShortcut }
        return saved
    }

    /// nil goes back to the default.
    public func setShortcut(_ shortcut: Shortcut?, for action: CaptureAction) {
        defaults.set(shortcut.flatMap { try? JSONEncoder().encode($0) }, forKey: Self.key(action))
    }

    /// The other capture already using this shortcut, if any.
    public func action(using shortcut: Shortcut, besides action: CaptureAction) -> CaptureAction? {
        CaptureAction.allCases.first { $0 != action && self.shortcut(for: $0).isSameKeys(as: shortcut) }
    }

    private static func key(_ action: CaptureAction) -> String { "shortcut.\(action.rawValue)" }
}
