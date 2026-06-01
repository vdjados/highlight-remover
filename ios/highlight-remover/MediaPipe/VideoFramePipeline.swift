@preconcurrency import AVFoundation
import UIKit

/// Обработка кадров на фоновой очереди (без захвата ViewModel в @Sendable closure).
final class VideoFramePipeline: @unchecked Sendable {
    private let landmarkerService: FaceLandmarkerService?
    private let queue = DispatchQueue(label: "face.video.pipeline")
    private var frameTimestampMs = 0

    init(landmarkerService: FaceLandmarkerService?) {
        self.landmarkerService = landmarkerService
    }

    func process(sampleBuffer: CMSampleBuffer, orientation: UIImage.Orientation) {
        queue.async { [self] in
            frameTimestampMs &+= 33
            landmarkerService?.detectAsync(
                sampleBuffer: sampleBuffer,
                orientation: orientation,
                timestampMs: frameTimestampMs
            )
        }
    }
}
