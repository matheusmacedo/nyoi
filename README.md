<p align="center">
  <img src="docs/icon.png" width="160" alt="Nyoi icon">
</p>

# Nyoi

**Screenshots that extend.**

A small screenshot tool for the macOS menu bar, in the spirit of CleanShot X. It captures an area, a window, the whole screen, or a long page by scrolling for you and stitching the frames together. Every capture is saved as a PNG and copied to the clipboard.

It runs locally and makes no network calls.

## What it does

| Shortcut | Capture |
|---|---|
| Ctrl+Shift+1 | Drag to select an area. Press Space to switch to picking a window, then click one. Esc cancels. |
| Ctrl+Shift+2 | The whole display under the mouse. |
| Ctrl+Shift+3 | Scrolling capture. Select the part of the page to capture, and Nyoi scrolls it and stitches the frames into one tall image. Esc stops early and keeps what it has. |

The same actions are in the menu bar icon, along with **Save To…** for picking the folder (Desktop by default), **Open Screenshots Folder**, **Shortcuts…** for changing the keys, and **Open at Login**.

Nyoi warns you when macOS already uses a shortcut. macOS doesn't say when another app does, so if a second app reacts too, pick different keys.

If a screenshot can't be saved, it's still on the clipboard. If a scrolling capture fails partway, Nyoi saves what it has and tells you.

Files are named like `Nyoi 2026-09-30 at 14.03.22.png` and saved at Retina resolution with 144 dpi, so they open at their on-screen size.

## Install

Nyoi is free. There's no download yet, so you build it on your Mac, which takes a few commands. You need macOS 14 or later.

1. Install Apple's Command Line Tools, if you don't have them or Xcode:

   ```bash
   xcode-select --install
   ```

2. Get the code, build it and copy it to Applications:

   ```bash
   git clone https://github.com/matheusmacedo/scouter-mac.git nyoi
   cd nyoi
   scripts/install.sh
   ```

3. Open it. Its icon appears in the menu bar, not the Dock.

   ```bash
   open /Applications/Nyoi.app
   ```

4. Press Ctrl+Shift+1. macOS asks for permission the first time, as described under [Permissions](#permissions).

To start it with your Mac, turn on **Open at Login** in its menu.

Please read the [disclaimers](#disclaimers) before you use it.

**Update:** run `git pull && scripts/install.sh` in the `nyoi` folder, then open it again.

**Uninstall:** turn off **Open at Login**, quit Nyoi, and delete it from Applications.

### Permissions

macOS asks for two permissions the first time:

- **Screen & System Audio Recording**, for every capture.
- **Accessibility**, for scrolling capture only, because Nyoi posts scroll events and listens for Esc.

Turn Nyoi on in System Settings > Privacy & Security for each, then quit and reopen it.

macOS may ask for these again after each update, because it ties them to the app's signature, which changes with every build. To avoid that, create a certificate once in Keychain Access: Certificate Assistant > Create a Certificate, name it `Nyoi Dev`, set Identity Type to Self Signed Root and Certificate Type to Code Signing, then set it to Always Trust. `bundle.sh` uses it when it finds it.

If a grant gets stuck, reset it and reopen the app:

```bash
tccutil reset ScreenCapture com.matheusmacedo.nyoi
tccutil reset Accessibility com.matheusmacedo.nyoi
```

## How scrolling capture works

Nyoi captures the selected area, posts a scroll event at its center, waits 300 ms and captures again. For each new frame it hashes every row and looks for the offset where the previous frame's rows line up with the new one's. Only the new rows get appended.

Sticky headers and footers are detected two ways: rows that stay identical in place, and rows at the edges that change every frame, like a blurred see-through header. Either way they appear once in the final image. The capture stops at the end of the page, after 20,000 px, when frames stop lining up, or when you press Esc. If the first scroll doesn't move anything, it tries the other direction once, which covers natural scrolling.

## Project layout

```
Sources/NyoiCore/       pure logic, no UI: overlap detection, scroll session, stitching,
                        coordinate conversion, window hit-testing, file naming, settings, shortcuts
Sources/Nyoi/           AppKit and ScreenCaptureKit glue: menu bar, overlay, capture, hotkeys
Tests/NyoiCoreTests/    Swift Testing suite for the core
Tests/NyoiTests/        saving and scrolling capture, with a fake page
scripts/bundle.sh       build and package Nyoi.app
scripts/test.sh         run the tests
scripts/install.sh      build and copy to /Applications
scripts/release.sh      build the notarized DMG
scripts/make-icon.swift draw the app and menu bar icons
```

## Tests

```bash
scripts/test.sh
```

With only the Command Line Tools installed, SwiftPM doesn't find the Swift Testing framework on its own. The script passes the extra search paths, so use it instead of plain `swift test`.

## Making a release

This needs an Apple Developer Program membership and full Xcode.

1. In Xcode, open Settings > Accounts > Manage Certificates and add a **Developer ID Application** certificate.
2. Save a login for Apple's notary service: `xcrun notarytool store-credentials nyoi-notary`
3. Set the version in `Resources/Info.plist`, then run `scripts/release.sh`. It signs, notarizes and writes `dist/Nyoi-<version>.dmg`.

`scripts/release.sh --test` makes a DMG without Apple's part, to check it locally.

## The name

Say "nyoy". Nyoi-bō is the Japanese name for the Monkey King's staff in *Journey to the West*, which grows as long as its owner wants.

## Disclaimers

- **No warranty.** Nyoi is a free personal project, provided as is. Check that a capture came out right before you rely on it, especially a scrolling one.
- **Not reviewed by Apple.** Nyoi isn't in the App Store and isn't notarized. You build it from the source here, so you can read what it does first.
- **What the permissions allow.** Screen Recording lets an app see everything on your screen, and Accessibility lets it control other apps. Nyoi uses the first to take the captures you ask for. It uses the second only during a scrolling capture, to scroll the page and notice Esc. You can skip Accessibility if you don't use scrolling capture.
- **Your captures stay on your Mac.** Nyoi makes no network calls. Captures go to the folder you pick and to the clipboard, where other apps can read them. If that folder syncs, like a Desktop in iCloud, so do they.
- **Be careful what you capture.** You're responsible for having the right to capture and share what's on your screen.
- **Not affiliated with anyone.** Nyoi isn't connected to or endorsed by Apple, CleanShot X, or Dragon Ball and its rights holders. Their names and trademarks belong to them. The icon is original.

## License

[MIT](LICENSE)
