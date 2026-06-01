import AVFoundation
import MediaPipeTasksVision
import UIKit

protocol FaceLandmarkerServiceLiveStreamDelegate: AnyObject {
    func faceLandmarkerService(
        _ faceLandmarkerService: FaceLandmarkerService,
        didFinishDetection result: FaceLandmarkerResultBundle?,
        error: Error?
    )
}

enum FaceLandmarkerComputeDelegate {
    case cpu
    case gpu

    var mediaPipeDelegate: Delegate {
        switch self {
        case .cpu: return .CPU
        case .gpu: return .GPU
        }
    }
}

final class FaceLandmarkerService: NSObject {
    weak var liveStreamDelegate: FaceLandmarkerServiceLiveStreamDelegate?

    private var faceLandmarker: FaceLandmarker?
    private let modelPath: String
    private let computeDelegate: FaceLandmarkerComputeDelegate

    init?(computeDelegate: FaceLandmarkerComputeDelegate = .cpu) {
        guard let path = Bundle.main.path(forResource: "face_landmarker", ofType: "task") else {
            return nil
        }
        self.modelPath = path
        self.computeDelegate = computeDelegate
        super.init()
        createFaceLandmarker()
    }

    private func createFaceLandmarker() {
        let options = FaceLandmarkerOptions()
        options.runningMode = .liveStream
        options.numFaces = 1
        options.minFaceDetectionConfidence = 0.5
        options.minFacePresenceConfidence = 0.5
        options.minTrackingConfidence = 0.5
        options.outputFaceBlendshapes = false
        options.baseOptions.modelAssetPath = modelPath
        options.baseOptions.delegate = computeDelegate.mediaPipeDelegate
        options.faceLandmarkerLiveStreamDelegate = self

        do {
            faceLandmarker = try FaceLandmarker(options: options)
        } catch {
            print("FaceLandmarker init error: \(error)")
        }
    }

    func detectAsync(sampleBuffer: CMSampleBuffer, orientation: UIImage.Orientation, timestampMs: Int) {
        guard let image = try? MPImage(sampleBuffer: sampleBuffer, orientation: orientation) else {
            return
        }
        do {
            try faceLandmarker?.detectAsync(image: image, timestampInMilliseconds: timestampMs)
        } catch {
            print("FaceLandmarker detectAsync error: \(error)")
        }
    }
}

extension FaceLandmarkerService: FaceLandmarkerLiveStreamDelegate {
    func faceLandmarker(
        _ faceLandmarker: FaceLandmarker,
        didFinishDetection result: FaceLandmarkerResult?,
        timestampInMilliseconds: Int,
        error: Error?
    ) {
        let bundle = FaceLandmarkerResultBundle(result: result, timestampMs: timestampInMilliseconds)
        liveStreamDelegate?.faceLandmarkerService(self, didFinishDetection: bundle, error: error)
    }
}

struct FaceLandmarkerResultBundle {
    let result: FaceLandmarkerResult?
    let timestampMs: Int
}
