import CoreGraphics
import Foundation

/// Контур лица + темя; глаза исключаются при inpaint (см. HighlightDetector iOS).
enum HeadRegionBuilder {
    private static let faceOvalIndices = [
        10, 338, 297, 332, 284, 251, 389, 356, 454, 323, 361, 288,
        397, 365, 379, 378, 400, 377,
        152, 148, 176, 149, 150, 136,
        172, 58, 132, 93, 234, 127, 162, 21, 54, 103, 67, 109
    ]

    static func facePolygon(
        landmarks: [FaceLandmarkPoint],
        upwardExtension: Float = 0.22
    ) -> [CGPoint] {
        guard landmarks.count > 50 else { return [] }

        var points: [CGPoint] = []
        for index in faceOvalIndices where index < landmarks.count {
            let lm = landmarks[index]
            points.append(CGPoint(x: CGFloat(lm.x), y: CGFloat(lm.y)))
        }
        guard points.count >= 3 else { return [] }

        let minY = points.map(\.y).min() ?? 0
        let maxY = points.map(\.y).max() ?? 1
        let centerX = points.map(\.x).reduce(0, +) / CGFloat(points.count)
        let spanY = max(maxY - minY, 0.05)

        var extended = points
        let topBand = points.filter { $0.y <= minY + spanY * 0.35 }
        for point in topBand {
            let shift = spanY * CGFloat(upwardExtension)
            extended.append(CGPoint(x: point.x, y: max(0, point.y - shift)))
        }
        extended.append(CGPoint(x: centerX, y: max(0, minY - spanY * CGFloat(upwardExtension * 1.1))))

        return convexHull(extended)
    }

    static func headPolygon(landmarks: [FaceLandmarkPoint], upwardExtension: Float = 0.22) -> [CGPoint] {
        facePolygon(landmarks: landmarks, upwardExtension: upwardExtension)
    }

    static func pixelPolygon(landmarks: [FaceLandmarkPoint], width: Int, height: Int) -> [CGPoint] {
        facePolygon(landmarks: landmarks).map {
            CGPoint(x: $0.x * CGFloat(width), y: $0.y * CGFloat(height))
        }
    }

    /// Нормализованные центры и радиусы глаз для исключения из inpaint.
    static func eyeExclusionCircles(landmarks: [FaceLandmarkPoint]) -> [(cx: CGFloat, cy: CGFloat, r: CGFloat)] {
        let left = eyeCircle(landmarks: landmarks, indices: [33, 133, 157, 158, 159, 160, 161, 246, 173])
        let right = eyeCircle(landmarks: landmarks, indices: [362, 398, 384, 385, 386, 387, 388, 466, 263, 249])
        return [left, right].compactMap { $0 }
    }

    private static func eyeCircle(landmarks: [FaceLandmarkPoint], indices: [Int]) -> (CGFloat, CGFloat, CGFloat)? {
        let pts = indices.compactMap { i -> CGPoint? in
            guard i < landmarks.count else { return nil }
            return CGPoint(x: CGFloat(landmarks[i].x), y: CGFloat(landmarks[i].y))
        }
        guard pts.count >= 2 else { return nil }
        let cx = pts.map(\.x).reduce(0, +) / CGFloat(pts.count)
        let cy = pts.map(\.y).reduce(0, +) / CGFloat(pts.count)
        let r = pts.map { hypot($0.x - cx, $0.y - cy) }.max() ?? 0.03
        return (cx, cy, r * 1.15)
    }

    private static func convexHull(_ points: [CGPoint]) -> [CGPoint] {
        guard points.count >= 3 else { return points }
        let sorted = points.sorted {
            if $0.x == $1.x { return $0.y < $1.y }
            return $0.x < $1.x
        }
        var lower: [CGPoint] = []
        for point in sorted {
            while lower.count >= 2, cross(lower[lower.count - 2], lower[lower.count - 1], point) <= 0 {
                lower.removeLast()
            }
            lower.append(point)
        }
        var upper: [CGPoint] = []
        for point in sorted.reversed() {
            while upper.count >= 2, cross(upper[upper.count - 2], upper[upper.count - 1], point) <= 0 {
                upper.removeLast()
            }
            upper.append(point)
        }
        lower.removeLast()
        upper.removeLast()
        return lower + upper
    }

    private static func cross(_ o: CGPoint, _ a: CGPoint, _ b: CGPoint) -> CGFloat {
        (a.x - o.x) * (b.y - o.y) - (a.y - o.y) * (b.x - o.x)
    }
}
