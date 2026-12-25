import Foundation
import Testing
@testable import TallshotCore

struct SettingsStoreTests {
    let fallback = URL(fileURLWithPath: "/tmp/tallshot-default", isDirectory: true)

    func withDefaults(_ body: (UserDefaults) throws -> Void) rethrows {
        let suite = "tallshot-tests-\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suite)!
        defer { defaults.removePersistentDomain(forName: suite) }
        try body(defaults)
    }

    @Test func usesDefaultFolderWhenNothingIsSaved() {
        withDefaults { defaults in
            #expect(SettingsStore(defaults: defaults, defaultFolder: fallback).saveFolder == fallback)
        }
    }

    @Test func remembersTheChosenFolderAcrossInstances() throws {
        try withDefaults { defaults in
            let dir = try makeTempDirectory()
            defer { try? FileManager.default.removeItem(at: dir) }
            SettingsStore(defaults: defaults, defaultFolder: fallback).saveFolder = dir
            #expect(SettingsStore(defaults: defaults, defaultFolder: fallback).saveFolder.path == dir.path)
        }
    }

    @Test func fallsBackWhenTheChosenFolderIsGone() throws {
        try withDefaults { defaults in
            let dir = try makeTempDirectory()
            let store = SettingsStore(defaults: defaults, defaultFolder: fallback)
            store.saveFolder = dir
            try FileManager.default.removeItem(at: dir)
            #expect(store.saveFolder == fallback)
        }
    }

    @Test func shortcutsDefaultSaveAndReset() {
        withDefaults { defaults in
            let store = SettingsStore(defaults: defaults, defaultFolder: fallback)
            #expect(store.shortcut(for: .screen).display == "⌃⇧2")
            let new = Shortcut(keyCode: 96, modifiers: Shortcut.command, key: "\u{F708}")
            store.setShortcut(new, for: .screen)
            #expect(SettingsStore(defaults: defaults, defaultFolder: fallback).shortcut(for: .screen) == new)
            store.setShortcut(nil, for: .screen)
            #expect(store.shortcut(for: .screen) == CaptureAction.screen.defaultShortcut)
        }
    }

    @Test func findsAShortcutAlreadyUsedByAnotherCapture() {
        withDefaults { defaults in
            let store = SettingsStore(defaults: defaults, defaultFolder: fallback)
            let area = CaptureAction.area.defaultShortcut
            #expect(store.action(using: area, besides: .screen) == .area)
            #expect(store.action(using: area, besides: .area) == nil)
        }
    }
}
