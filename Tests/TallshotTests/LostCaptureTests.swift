import AppKit
import Testing
@testable import Tallshot

private struct Boom: Error {}

/// A page of random grey rows, seen through a window that `scroll` moves.
@MainActor
private final class FakePage {
    let width = 64, view = 200, pageHeight: Int
    var top = 0, shots = 0
    var failAfterShots = Int.max
    private let pixels: [UInt8]

    init(pageHeight: Int) {
        self.pageHeight = pageHeight
        var rng = SystemRandomNumberGenerator()
        pixels = (0 ..< 64 * pageHeight).map { _ in UInt8.random(in: 0 ... 255, using: &rng) }
    }

    func scroll(_ delta: Int32) { top = min(max(0, top - Int(delta)), pageHeight - view) }

    func shot() throws -> Capture {
        shots += 1
        if shots > failAfterShots { throw Boom() }
        let data = Data(pixels[(top * width) ..< ((top + view) * width)])
        let image = CGImage(width: width, height: view, bitsPerComponent: 8, bitsPerPixel: 8, bytesPerRow: width,
                            space: CGColorSpaceCreateDeviceGray(), bitmapInfo: CGBitmapInfo(rawValue: 0),
                            provider: CGDataProvider(data: data as CFData)!, decode: nil, shouldInterpolate: false,
                            intent: .defaultIntent)!
        return Capture(image: image, scale: 1)
    }

    func capturer() -> ScrollCapturer {
        ScrollCapturer(capture: { _ in try self.shot() }, scroll: { delta, _ in self.scroll(delta) })
    }
    var rect: CGRect { CGRect(x: 0, y: 0, width: width, height: view) }
}

@MainActor
struct LostCaptureTests {
    @Test func failedSaveStillLeavesTheShotOnTheClipboard() async throws {
        let blocker = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        try Data().write(to: blocker)
        let board = NSPasteboard(name: .init(UUID().uuidString))
        defer { board.releaseGlobally(); try? FileManager.default.removeItem(at: blocker) }
        // A folder inside a plain file can't be created, so the save has to fail.
        let output = Output(folder: { blocker.appendingPathComponent("sub") }, pasteboard: board)
        await #expect(throws: (any Error).self) { try await output.deliver(FakePage(pageHeight: 200).shot()) }
        #expect(board.data(forType: .png) != nil)
    }

    @Test func errorMidScrollKeepsWhatWasCaptured() async throws {
        let page = FakePage(pageHeight: 2000)
        page.failAfterShots = 5  // first frame, then two settled steps of two shots each
        let capture = try await page.capturer().captureFrames(rect: page.rect)
        #expect(capture.image.height == 200 + 2 * 120)
        #expect(capture.note != nil)
    }

    @Test func errorBeforeAnyScrollIsStillReported() async {
        let page = FakePage(pageHeight: 2000)
        page.failAfterShots = 1
        await #expect(throws: Boom.self) { try await page.capturer().captureFrames(rect: page.rect) }
    }

    @Test func capturesAWholePage() async throws {
        let page = FakePage(pageHeight: 500)
        let capture = try await page.capturer().captureFrames(rect: page.rect)
        #expect(capture.image.height == 500)
        #expect(capture.note == nil)
    }
}
