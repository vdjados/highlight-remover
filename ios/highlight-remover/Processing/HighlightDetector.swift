import CoreGraphics
import Foundation

/// Детекция световых зайчиков (засветов) внутри маски головы.
enum HighlightDetector {
    struct Config {
        var brightnessThreshold: UInt8 = 192
        var chromaSpreadThreshold: UInt8 = 42
        var localContrastDelta: Int = 28
        var minBlobArea: Int = 6
    }

    static func buildMask(
        rgba: UnsafeMutablePointer<UInt8>,
        width: Int,
        height: Int,
        bytesPerRow: Int,
        headPolygon: [CGPoint],
        config: Config = Config()
    ) -> [UInt8] {
        let count = width * height
        var mask = [UInt8](repeating: 0, count: count)
        guard headPolygon.count >= 3 else { return mask }

        let bounds = boundingRect(headPolygon)
        let minX = max(0, Int(bounds.minX))
        let maxX = min(width - 1, Int(bounds.maxX))
        let minY = max(0, Int(bounds.minY))
        let maxY = min(height - 1, Int(bounds.maxY))

        for y in minY...maxY {
            for x in minX...maxX {
                let idx = y * width + x
                let point = CGPoint(x: CGFloat(x) + 0.5, y: CGFloat(y) + 0.5)
                guard pointInPolygon(point, headPolygon) else { continue }

                let offset = y * bytesPerRow + x * 4
                let b = rgba[offset]
                let g = rgba[offset + 1]
                let r = rgba[offset + 2]
                let maxC = max(r, max(g, b))
                let minC = min(r, min(g, b))

                let isBright = maxC >= config.brightnessThreshold
                let isSpecular = maxC - minC <= config.chromaSpreadThreshold
                let localMean = localBrightnessMean(
                    rgba: rgba,
                    x: x,
                    y: y,
                    width: width,
                    height: height,
                    bytesPerRow: bytesPerRow,
                    radius: 5
                )
                let contrast = Int(maxC) - localMean

                if isBright && isSpecular && contrast >= config.localContrastDelta {
                    mask[idx] = 255
                }
            }
        }

        dilateMask(&mask, width: width, height: height, iterations: 2)
        removeSmallBlobs(&mask, width: width, height: height, minArea: config.minBlobArea)
        return mask
    }

    private static func localBrightnessMean(
        rgba: UnsafeMutablePointer<UInt8>,
        x: Int,
        y: Int,
        width: Int,
        height: Int,
        bytesPerRow: Int,
        radius: Int
    ) -> Int {
        var sum = 0
        var count = 0
        for dy in -radius...radius {
            for dx in -radius...radius {
                if dx == 0 && dy == 0 { continue }
                let nx = x + dx
                let ny = y + dy
                guard nx >= 0, ny >= 0, nx < width, ny < height else { continue }
                let offset = ny * bytesPerRow + nx * 4
                let r = rgba[offset + 2]
                let g = rgba[offset + 1]
                let b = rgba[offset]
                sum += Int(max(r, max(g, b)))
                count += 1
            }
        }
        return count > 0 ? sum / count : 0
    }

    private static func boundingRect(_ polygon: [CGPoint]) -> CGRect {
        let xs = polygon.map(\.x)
        let ys = polygon.map(\.y)
        let minX = xs.min() ?? 0
        let maxX = xs.max() ?? 0
        let minY = ys.min() ?? 0
        let maxY = ys.max() ?? 0
        return CGRect(x: minX, y: minY, width: maxX - minX, height: maxY - minY)
    }

    private static func pointInPolygon(_ point: CGPoint, _ polygon: [CGPoint]) -> Bool {
        guard polygon.count >= 3 else { return false }
        var inside = false
        var j = polygon.count - 1
        for i in 0..<polygon.count {
            let pi = polygon[i]
            let pj = polygon[j]
            let intersect = ((pi.y > point.y) != (pj.y > point.y))
                && (point.x < (pj.x - pi.x) * (point.y - pi.y) / (pj.y - pi.y + 0.0001) + pi.x)
            if intersect { inside.toggle() }
            j = i
        }
        return inside
    }

    private static func dilateMask(_ mask: inout [UInt8], width: Int, height: Int, iterations: Int) {
        for _ in 0..<iterations {
            let source = mask
            for y in 1..<(height - 1) {
                for x in 1..<(width - 1) {
                    let idx = y * width + x
                    if source[idx] == 255 { continue }
                    var hit = false
                    for dy in -1...1 where !hit {
                        for dx in -1...1 {
                            if source[(y + dy) * width + (x + dx)] == 255 {
                                hit = true
                                break
                            }
                        }
                    }
                    if hit { mask[idx] = 255 }
                }
            }
        }
    }

    private static func removeSmallBlobs(_ mask: inout [UInt8], width: Int, height: Int, minArea: Int) {
        var visited = [Bool](repeating: false, count: mask.count)
        for y in 0..<height {
            for x in 0..<width {
                let start = y * width + x
                guard mask[start] == 255, !visited[start] else { continue }

                var queue = [start]
                var component: [Int] = []
                visited[start] = true

                while let idx = queue.popLast() {
                    component.append(idx)
                    let cx = idx % width
                    let cy = idx / width
                    let neighbors = [
                        (cx - 1, cy), (cx + 1, cy), (cx, cy - 1), (cx, cy + 1)
                    ]
                    for (nx, ny) in neighbors where nx >= 0 && ny >= 0 && nx < width && ny < height {
                        let nIdx = ny * width + nx
                        guard mask[nIdx] == 255, !visited[nIdx] else { continue }
                        visited[nIdx] = true
                        queue.append(nIdx)
                    }
                }

                if component.count < minArea {
                    for idx in component {
                        mask[idx] = 0
                    }
                }
            }
        }
    }
}
