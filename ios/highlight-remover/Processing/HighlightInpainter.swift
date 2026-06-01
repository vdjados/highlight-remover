import Foundation

/// Мягкое ослабление засветов: частичная подмена цветом окружения.
enum HighlightInpainter {
    /// Доля «исправленного» цвета (остальное — оригинал).
    private static let blendStrength: Float = 0.85

    static func inpaint(
        rgba: UnsafeMutablePointer<UInt8>,
        width: Int,
        height: Int,
        bytesPerRow: Int,
        mask: [UInt8]
    ) {
        guard mask.contains(255) else { return }

        var replacements: [(Int, UInt8, UInt8, UInt8)] = []
        for y in 1..<(height - 1) {
            for x in 1..<(width - 1) {
                let idx = y * width + x
                guard mask[idx] == 255 else { continue }

                let offset = y * bytesPerRow + x * 4
                let origB = rgba[offset]
                let origG = rgba[offset + 1]
                let origR = rgba[offset + 2]

                var sumR = 0, sumG = 0, sumB = 0, count = 0
                for radius in 3...7 where count == 0 {
                    for dy in -radius...radius {
                        for dx in -radius...radius {
                            if dx == 0 && dy == 0 { continue }
                            let nx = x + dx
                            let ny = y + dy
                            guard nx >= 0, ny >= 0, nx < width, ny < height else { continue }
                            let nIdx = ny * width + nx
                            guard mask[nIdx] == 0 else { continue }
                            let nOff = ny * bytesPerRow + nx * 4
                            sumB += Int(rgba[nOff])
                            sumG += Int(rgba[nOff + 1])
                            sumR += Int(rgba[nOff + 2])
                            count += 1
                        }
                    }
                }

                guard count > 0 else { continue }
                let fixR = sumR / count
                let fixG = sumG / count
                let fixB = sumB / count
                let t = blendStrength
                let outR = UInt8(clamping: Int(Float(origR) * (1 - t) + Float(fixR) * t))
                let outG = UInt8(clamping: Int(Float(origG) * (1 - t) + Float(fixG) * t))
                let outB = UInt8(clamping: Int(Float(origB) * (1 - t) + Float(fixB) * t))
                replacements.append((offset, outR, outG, outB))
            }
        }

        for (offset, r, g, b) in replacements {
            rgba[offset + 2] = r
            rgba[offset + 1] = g
            rgba[offset] = b
        }
    }
}
