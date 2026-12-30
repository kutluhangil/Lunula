import AppKit
import CoreGraphics
import CoreImage
import CoreImage.CIFilterBuiltins
import Foundation

/// Generates crisp, scannable QR code images on-device using CoreImage (zero network, zero dependencies).
public enum QRCodeGenerator {
    public static func makeImage(from rawText: String, dimension: CGFloat = 180) -> NSImage? {
        let trimmed = rawText.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty, let payload = trimmed.data(using: .utf8) else { return nil }

        let filter = CIFilter.qrCodeGenerator()
        filter.message = payload
        filter.correctionLevel = "M"
        guard let output = filter.outputImage else { return nil }

        let extent = output.extent.integral
        guard extent.width > 0, extent.height > 0 else { return nil }

        let targetPixels = max(64, Int(dimension.rounded()))
        // CPU renderer renders tiny QR bitmaps in <0.1 ms without loading ~175 MB of Metal CoreImage shaders.
        let context = CIContext(options: [.useSoftwareRenderer: true])
        guard let smallCG = context.createCGImage(output, from: extent) else { return nil }

        guard
            let cgCtx = CGContext(
                data: nil,
                width: targetPixels,
                height: targetPixels,
                bitsPerComponent: 8,
                bytesPerRow: 0,
                space: CGColorSpaceCreateDeviceRGB(),
                bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)
        else { return nil }

        // White quiet zone + crisp nearest-neighbor scaling so phones scan immediately.
        cgCtx.setFillColor(CGColor(red: 1, green: 1, blue: 1, alpha: 1))
        cgCtx.fill(CGRect(x: 0, y: 0, width: targetPixels, height: targetPixels))
        cgCtx.interpolationQuality = .none
        let inset = max(8, targetPixels / 14)
        let drawRect = CGRect(
            x: inset, y: inset, width: targetPixels - inset * 2, height: targetPixels - inset * 2)
        cgCtx.draw(smallCG, in: drawRect)

        guard let finalCG = cgCtx.makeImage() else { return nil }
        return NSImage(cgImage: finalCG, size: NSSize(width: dimension, height: dimension))
    }
}
