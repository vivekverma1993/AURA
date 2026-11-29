import UIKit
import simd

/// Extracts a dominant color palette from an image using k-means on a downsampled copy.
enum PaletteExtractor {
    static func extract(from image: UIImage, count: Int = 5, seed: Int = 42) -> [String] {
        let pixels = samplePixels(image, side: 48)
        guard !pixels.isEmpty else { return [] }
        let k = min(count, max(1, pixels.count))
        var rng = SeededRNG(seed: seed)
        var centers: [SIMD3<Float>] = (0..<k).map { _ in pixels[Int(rng.unit() * CGFloat(pixels.count - 1))] }
        var assign = [Int](repeating: 0, count: pixels.count)
        for _ in 0..<12 {
            for (i, p) in pixels.enumerated() {
                var best = 0, bd = Float.greatestFiniteMagnitude
                for (ci, c) in centers.enumerated() { let d = simd_distance_squared(p, c); if d < bd { bd = d; best = ci } }
                assign[i] = best
            }
            var sums = [SIMD3<Float>](repeating: .zero, count: k), counts = [Int](repeating: 0, count: k)
            for (i, a) in assign.enumerated() { sums[a] += pixels[i]; counts[a] += 1 }
            for ci in 0..<k where counts[ci] > 0 { centers[ci] = sums[ci] / Float(counts[ci]) }
        }
        var counts = [Int](repeating: 0, count: k)
        for a in assign { counts[a] += 1 }
        let order = (0..<k).filter { counts[$0] > 0 }.sorted { counts[$0] > counts[$1] }
        return order.map { i in
            let c = centers[i]
            return UIColor(red: CGFloat(c.x), green: CGFloat(c.y), blue: CGFloat(c.z), alpha: 1).hexString
        }
    }

    private static func samplePixels(_ image: UIImage, side: Int) -> [SIMD3<Float>] {
        guard let cg = image.cgImage else { return [] }
        let w = side, h = side
        var data = [UInt8](repeating: 0, count: w * h * 4)
        guard let ctx = CGContext(data: &data, width: w, height: h, bitsPerComponent: 8, bytesPerRow: w * 4, space: CGColorSpaceCreateDeviceRGB(), bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue) else { return [] }
        ctx.interpolationQuality = .medium
        ctx.draw(cg, in: CGRect(x: 0, y: 0, width: w, height: h))
        return stride(from: 0, to: data.count, by: 4).compactMap { i in
            guard data[i + 3] > 200 else { return nil }
            return SIMD3<Float>(Float(data[i]) / 255, Float(data[i + 1]) / 255, Float(data[i + 2]) / 255)
        }
    }
}
