import AVFoundation
import CoreGraphics
import CoreImage
import CoreVideo
import UIKit

final class FrameProcessor {
    private let ciContext = CIContext(options: [.useSoftwareRenderer: false])
    private var reusableBuffer: CVPixelBuffer?

    struct Result {
        let pixelBuffer: CVPixelBuffer
        let highlightCount: Int
        let headDetected: Bool
    }

    func process(
        sampleBuffer: CMSampleBuffer,
        landmarks: [FaceLandmarkPoint],
        orientation: UIImage.Orientation
    ) -> Result? {
        guard let source = CMSampleBufferGetImageBuffer(sampleBuffer),
              landmarks.count > 50
        else { return nil }

        let oriented = orientedPixelBuffer(from: source, orientation: orientation) ?? source
        let width = CVPixelBufferGetWidth(oriented)
        let height = CVPixelBufferGetHeight(oriented)

        guard let working = copyPixelBuffer(oriented, width: width, height: height) else { return nil }

        CVPixelBufferLockBaseAddress(working, [])
        defer { CVPixelBufferUnlockBaseAddress(working, []) }

        guard let base = CVPixelBufferGetBaseAddress(working) else { return nil }
        let bytesPerRow = CVPixelBufferGetBytesPerRow(working)
        let rgba = base.assumingMemoryBound(to: UInt8.self)

        let polygon = HeadRegionBuilder.pixelPolygon(
            landmarks: landmarks,
            width: width,
            height: height
        )
        let mask = HighlightDetector.buildMask(
            rgba: rgba,
            width: width,
            height: height,
            bytesPerRow: bytesPerRow,
            headPolygon: polygon
        )
        clearMaskInsideEyes(
            mask: &mask,
            width: width,
            height: height,
            landmarks: landmarks
        )
        let highlightCount = mask.filter { $0 == 255 }.count
        HighlightInpainter.inpaint(
            rgba: rgba,
            width: width,
            height: height,
            bytesPerRow: bytesPerRow,
            mask: mask
        )

        return Result(
            pixelBuffer: working,
            highlightCount: highlightCount,
            headDetected: true
        )
    }

    private func orientedPixelBuffer(
        from buffer: CVPixelBuffer,
        orientation: UIImage.Orientation
    ) -> CVPixelBuffer? {
        let ciImage = CIImage(cvPixelBuffer: buffer).oriented(forExifOrientation: exifOrientation(orientation))
        let extent = ciImage.extent.integral
        guard extent.width > 0, extent.height > 0 else { return nil }

        var output: CVPixelBuffer?
        let attrs: [String: Any] = [
            kCVPixelBufferCGImageCompatibilityKey as String: true,
            kCVPixelBufferCGBitmapContextCompatibilityKey as String: true
        ]
        CVPixelBufferCreate(
            kCFAllocatorDefault,
            Int(extent.width),
            Int(extent.height),
            kCVPixelFormatType_32BGRA,
            attrs as CFDictionary,
            &output
        )
        guard let out = output else { return nil }
        ciContext.render(ciImage, to: out)
        return out
    }

    private func copyPixelBuffer(_ source: CVPixelBuffer, width: Int, height: Int) -> CVPixelBuffer? {
        if reusableBuffer == nil
            || CVPixelBufferGetWidth(reusableBuffer!) != width
            || CVPixelBufferGetHeight(reusableBuffer!) != height {
            var buffer: CVPixelBuffer?
            CVPixelBufferCreate(
                kCFAllocatorDefault,
                width,
                height,
                kCVPixelFormatType_32BGRA,
                nil,
                &buffer
            )
            reusableBuffer = buffer
        }
        guard let dest = reusableBuffer else { return nil }

        CVPixelBufferLockBaseAddress(source, .readOnly)
        CVPixelBufferLockBaseAddress(dest, [])
        defer {
            CVPixelBufferUnlockBaseAddress(source, .readOnly)
            CVPixelBufferUnlockBaseAddress(dest, [])
        }

        guard let srcBase = CVPixelBufferGetBaseAddress(source),
              let dstBase = CVPixelBufferGetBaseAddress(dest)
        else { return nil }

        let srcRow = CVPixelBufferGetBytesPerRow(source)
        let dstRow = CVPixelBufferGetBytesPerRow(dest)
        let copyWidth = min(srcRow, dstRow)
        for y in 0..<height {
            memcpy(dstBase.advanced(by: y * dstRow), srcBase.advanced(by: y * srcRow), copyWidth)
        }
        return dest
    }

    private func clearMaskInsideEyes(
        mask: inout [UInt8],
        width: Int,
        height: Int,
        landmarks: [FaceLandmarkPoint]
    ) {
        for circle in HeadRegionBuilder.eyeExclusionCircles(landmarks: landmarks) {
            let cx = Int(circle.cx * CGFloat(width))
            let cy = Int(circle.cy * CGFloat(height))
            let r = Int(circle.r * CGFloat(max(width, height)))
            for y in max(0, cy - r)...min(height - 1, cy + r) {
                for x in max(0, cx - r)...min(width - 1, cx + r) {
                    let dx = x - cx
                    let dy = y - cy
                    if dx * dx + dy * dy <= r * r {
                        mask[y * width + x] = 0
                    }
                }
            }
        }
    }

    private func exifOrientation(_ orientation: UIImage.Orientation) -> Int32 {
        switch orientation {
        case .up: return 1
        case .down: return 3
        case .left: return 8
        case .right: return 6
        case .upMirrored: return 2
        case .downMirrored: return 4
        case .leftMirrored: return 5
        case .rightMirrored: return 7
        @unknown default: return 1
        }
    }
}
