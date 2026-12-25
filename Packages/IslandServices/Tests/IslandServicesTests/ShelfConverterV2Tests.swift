import AppKit
import Foundation
import PDFKit
import Testing

@testable import IslandServices

@Suite struct ShelfConverterV2Tests {
    private func makeTempDir() throws -> URL {
        let dir = FileManager.default.temporaryDirectory.appendingPathComponent("lunula-shelfv2-\(UUID().uuidString)")
        try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        return dir
    }

    private func writePNG(width: Int, height: Int, to url: URL) throws {
        let rep = NSBitmapImageRep(
            bitmapDataPlanes: nil, pixelsWide: width, pixelsHigh: height,
            bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true, isPlanar: false,
            colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0)!
        NSGraphicsContext.saveGraphicsState()
        NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: rep)
        NSColor.systemIndigo.setFill()
        NSBezierPath(rect: NSRect(x: 0, y: 0, width: width, height: height)).fill()
        NSColor.systemOrange.setFill()
        NSBezierPath(ovalIn: NSRect(x: width / 4, y: height / 4, width: width / 2, height: height / 2)).fill()
        NSGraphicsContext.restoreGraphicsState()
        let data = rep.representation(using: .png, properties: [:])!
        try data.write(to: url)
    }

    @Test func mergePDFsCombinesPDFsAndImageIntoExpectedPageCount() throws {
        let dir = try makeTempDir()
        defer { try? FileManager.default.removeItem(at: dir) }

        let img1 = dir.appendingPathComponent("a.png")
        let img2 = dir.appendingPathComponent("b.png")
        try writePNG(width: 200, height: 150, to: img1)
        try writePNG(width: 200, height: 150, to: img2)

        let pdf1 = try ShelfConverter.convertImage(at: img1, to: .pdf, in: dir)
        let merged = try ShelfConverter.mergePDFs(urls: [pdf1, img2], in: dir)
        let doc = PDFDocument(url: merged)
        #expect(doc?.pageCount == 2)
    }

    @Test func compressImageDownscalesLargePNG() throws {
        let dir = try makeTempDir()
        defer { try? FileManager.default.removeItem(at: dir) }

        let large = dir.appendingPathComponent("big.png")
        try writePNG(width: 2400, height: 1200, to: large)

        let compressed = try ShelfConverter.compressImage(at: large, maxDimension: 800, quality: 0.72, in: dir)
        #expect(compressed.pathExtension.lowercased() == "jpg")
        let image = NSImage(contentsOf: compressed)
        let rep = image?.representations.first
        #expect(rep != nil)
        #expect((rep?.pixelsWide ?? 0) <= 800)
        #expect((rep?.pixelsHigh ?? 0) <= 800)
    }

    @Test func qrCodeGeneratorReturnsImageForTextAndNilForEmpty() {
        #expect(QRCodeGenerator.makeImage(from: "   ") == nil)
        let qr = QRCodeGenerator.makeImage(from: "https://github.com/kutluhangil/Lunula", dimension: 160)
        #expect(qr != nil)
        #expect(Int((qr?.size.width ?? 0).rounded()) == 160)
    }

    @Test func extractArchiveEnforcesSizeAndEntryLimitsAndCleansUp() throws {
        let dir = try makeTempDir()
        defer { try? FileManager.default.removeItem(at: dir) }

        let f1 = dir.appendingPathComponent("one.txt")
        let f2 = dir.appendingPathComponent("two.txt")
        try Data(repeating: 0x41, count: 4096).write(to: f1)
        try Data(repeating: 0x42, count: 4096).write(to: f2)

        let zip = try ShelfConverter.createArchive(from: [f1, f2], in: dir)
        let outDir = dir.appendingPathComponent("out")

        // Exceeding total uncompressed byte limit must throw archiveLimitExceeded and leave outDir clean.
        #expect(throws: ShelfConverterError.archiveLimitExceeded) {
            _ = try ShelfConverter.extractArchive(at: zip, in: outDir, maxTotalBytes: 2048)
        }
        let leftoverAfterBytes = (try? FileManager.default.contentsOfDirectory(atPath: outDir.path())) ?? []
        #expect(leftoverAfterBytes.isEmpty)

        // Exceeding entry count limit must also throw archiveLimitExceeded.
        #expect(throws: ShelfConverterError.archiveLimitExceeded) {
            _ = try ShelfConverter.extractArchive(at: zip, in: outDir, maxEntries: 1)
        }
        let leftoverAfterEntries = (try? FileManager.default.contentsOfDirectory(atPath: outDir.path())) ?? []
        #expect(leftoverAfterEntries.isEmpty)

        // Within limits succeeds cleanly.
        let extracted = try ShelfConverter.extractArchive(at: zip, in: outDir)
        #expect(FileManager.default.fileExists(atPath: extracted.path()))
    }
}
