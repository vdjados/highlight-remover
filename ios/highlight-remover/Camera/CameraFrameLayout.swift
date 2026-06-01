import AVFoundation
import CoreMedia
import UIKit

/// Геометрия кадра камеры и ориентация, с которой кадр уходит в MediaPipe (`MPImage`).
struct CameraFrameLayout: Equatable {
    let bufferWidth: Int
    let bufferHeight: Int
    let orientation: UIImage.Orientation

    /// Размер изображения после применения `orientation` (как у `MPImage` / landmarks).
    var orientedSize: CGSize {
        let bufferSize = CGSize(width: bufferWidth, height: bufferHeight)
        switch orientation {
        case .left, .leftMirrored, .right, .rightMirrored:
            // Сенсор обычно отдаёт landscape (width > height); после поворота 90° — portrait.
            // Если буфер уже portrait (например iOS уже повернул выход), повторно не меняем местами.
            if bufferSize.width > bufferSize.height {
                return CGSize(width: bufferSize.height, height: bufferSize.width)
            }
            return bufferSize
        default:
            return bufferSize
        }
    }

    init(bufferWidth: Int, bufferHeight: Int, orientation: UIImage.Orientation) {
        self.bufferWidth = bufferWidth
        self.bufferHeight = bufferHeight
        self.orientation = orientation
    }

    init?(sampleBuffer: CMSampleBuffer, orientation: UIImage.Orientation) {
        guard let pixelBuffer = CMSampleBufferGetImageBuffer(sampleBuffer) else { return nil }
        self.init(
            bufferWidth: CVPixelBufferGetWidth(pixelBuffer),
            bufferHeight: CVPixelBufferGetHeight(pixelBuffer),
            orientation: orientation
        )
    }
}

/// Перевод нормализованных landmarks (0…1 в oriented image) в координаты `UIView` превью.
enum LandmarkOverlayMapper {
    static func viewPoint(
        for landmark: FaceLandmarkPoint,
        viewSize: CGSize,
        frameLayout: CameraFrameLayout
    ) -> CGPoint {
        viewPoint(
            normalized: CGPoint(x: CGFloat(landmark.x), y: CGFloat(landmark.y)),
            viewSize: viewSize,
            orientedImageSize: frameLayout.orientedSize
        )
    }

    static func viewPoint(
        normalized: CGPoint,
        viewSize: CGSize,
        orientedImageSize: CGSize
    ) -> CGPoint {
        guard viewSize.width > 0,
              viewSize.height > 0,
              orientedImageSize.width > 0,
              orientedImageSize.height > 0
        else {
            return .zero
        }

        // Тот же масштаб и обрезка, что у `AVLayerVideoGravity.resizeAspectFill`.
        let scale = max(
            viewSize.width / orientedImageSize.width,
            viewSize.height / orientedImageSize.height
        )
        let scaledWidth = orientedImageSize.width * scale
        let scaledHeight = orientedImageSize.height * scale
        let offsetX = (viewSize.width - scaledWidth) / 2
        let offsetY = (viewSize.height - scaledHeight) / 2

        return CGPoint(
            x: normalized.x * scaledWidth + offsetX,
            y: normalized.y * scaledHeight + offsetY
        )
    }
}
