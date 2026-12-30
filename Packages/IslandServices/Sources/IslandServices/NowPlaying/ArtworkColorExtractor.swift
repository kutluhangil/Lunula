import CoreGraphics
import Foundation
import ImageIO
import IslandCore

/// Dominant artwork colours extracted purely via ImageIO + CoreGraphics (32×32 RGBA8 downsample + 4-cluster k-means).
/// Avoids instantiating a Metal `CIContext`, which loads ~175 MB of precompiled CoreImage uber-shaders into dirty RAM.
public enum ArtworkColorExtractor {
    private static let sampleSide = 32
    private static let clusterCount = 4
    private static let iterations = 5

    public static func weightedColors(from imageData: Data) -> [WeightedColor] {
        guard let source = CGImageSourceCreateWithData(imageData as CFData, nil) else { return [] }
        let thumbOptions: [CFString: Any] = [
            kCGImageSourceCreateThumbnailFromImageAlways: true,
            kCGImageSourceCreateThumbnailWithTransform: true,
            kCGImageSourceThumbnailMaxPixelSize: sampleSide,
            kCGImageSourceShouldCacheImmediately: false,
        ]
        guard
            let cgImage = CGImageSourceCreateThumbnailAtIndex(source, 0, thumbOptions as CFDictionary)
                ?? CGImageSourceCreateImageAtIndex(source, 0, nil),
            cgImage.width > 0, cgImage.height > 0
        else { return [] }

        let width = min(sampleSide, cgImage.width)
        let height = min(sampleSide, cgImage.height)
        guard width > 0, height > 0 else { return [] }

        var rgba = [UInt8](repeating: 0, count: width * height * 4)
        let colorSpace = CGColorSpace(name: CGColorSpace.sRGB) ?? CGColorSpaceCreateDeviceRGB()
        guard
            let ctx = CGContext(
                data: &rgba,
                width: width,
                height: height,
                bitsPerComponent: 8,
                bytesPerRow: width * 4,
                space: colorSpace,
                bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue | CGBitmapInfo.byteOrder32Big.rawValue)
        else { return [] }

        ctx.interpolationQuality = .low
        ctx.draw(cgImage, in: CGRect(x: 0, y: 0, width: width, height: height))

        let pixelCount = width * height
        var samples: [(r: Double, g: Double, b: Double)] = []
        samples.reserveCapacity(pixelCount)
        for idx in 0..<pixelCount {
            let base = idx * 4
            let alpha = Double(rgba[base + 3]) / 255.0
            guard alpha > 0.05 else { continue }
            let inv = 1.0 / (255.0 * alpha)
            let r = min(max(Double(rgba[base]) * inv, 0), 1)
            let g = min(max(Double(rgba[base + 1]) * inv, 0), 1)
            let b = min(max(Double(rgba[base + 2]) * inv, 0), 1)
            samples.append((r, g, b))
        }
        guard !samples.isEmpty else { return [] }

        // Deterministic evenly-spaced initial centroids.
        let k = min(clusterCount, samples.count)
        var centroids: [(r: Double, g: Double, b: Double)] = (0..<k).map { i in
            samples[(i * samples.count) / k]
        }
        var counts = [Int](repeating: 0, count: k)

        for _ in 0..<iterations {
            var sumR = [Double](repeating: 0, count: k)
            var sumG = [Double](repeating: 0, count: k)
            var sumB = [Double](repeating: 0, count: k)
            counts = [Int](repeating: 0, count: k)

            for p in samples {
                var best = 0
                var bestDist = Double.greatestFiniteMagnitude
                for c in 0..<k {
                    let dr = p.r - centroids[c].r
                    let dg = p.g - centroids[c].g
                    let db = p.b - centroids[c].b
                    // Perceptual luma weighting (redmean approximation).
                    let dist = 2.0 * dr * dr + 4.0 * dg * dg + 3.0 * db * db
                    if dist < bestDist {
                        bestDist = dist
                        best = c
                    }
                }
                sumR[best] += p.r
                sumG[best] += p.g
                sumB[best] += p.b
                counts[best] += 1
            }

            for c in 0..<k where counts[c] > 0 {
                let inv = 1.0 / Double(counts[c])
                centroids[c] = (sumR[c] * inv, sumG[c] * inv, sumB[c] * inv)
            }
        }

        let total = Double(samples.count)
        return (0..<k).compactMap { c -> WeightedColor? in
            guard counts[c] > 0 else { return nil }
            let col = centroids[c]
            return WeightedColor(
                color: RGBAColor(red: col.r, green: col.g, blue: col.b),
                weight: Double(counts[c]) / total)
        }
    }
}
