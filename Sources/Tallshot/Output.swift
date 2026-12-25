import AppKit
import TallshotCore

enum OutputError: LocalizedError {
    case encodingFailed
    case saveFailed(folder: URL, reason: String)

    var errorDescription: String? {
        switch self {
        case .encodingFailed: "Couldn't encode the screenshot as PNG."
        case .saveFailed(let folder, _): "Couldn't save to \"\(folder.lastPathComponent)\". The screenshot is on your clipboard."
        }
    }

    var recoverySuggestion: String? {
        switch self {
        case .encodingFailed: nil
        case .saveFailed(_, let reason): "\(reason)\n\nPaste it somewhere to keep it, or pick another folder with Save To… in the menu."
        }
    }
}

struct Output {
    let folder: () -> URL
    var pasteboard = NSPasteboard.general

    @discardableResult
    func deliver(_ capture: Capture) async throws -> URL {
        let image = capture.image, scale = capture.scale
        guard let png = await (Task.detached { ImageEncoding.png(image, scale: scale) }).value else {
            throw OutputError.encodingFailed
        }
        // Clipboard first, so a full disk or a blocked folder can't lose the shot.
        copyToClipboard(png: png)
        let dir = folder()
        do {
            try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
            let url = CaptureNaming.uniqueURL(in: dir, date: Date())
            try png.write(to: url)
            return url
        } catch {
            throw OutputError.saveFailed(folder: dir, reason: error.localizedDescription)
        }
    }

    /// PNG only; every app that accepts a screenshot paste reads PNG.
    private func copyToClipboard(png: Data) {
        let item = NSPasteboardItem()
        item.setData(png, forType: .png)
        pasteboard.clearContents()
        pasteboard.writeObjects([item])
    }
}
