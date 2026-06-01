import AVFoundation
import Combine
import CoreImage
import Foundation
import MediaPipeTasksVision
import UIKit

final class HighlightRemovalViewModel: ObservableObject {
    @Published var statusText = "Инициализация..."
    @Published var faceDetected = false
    @Published var removalEnabled = true
    @Published var highlightPixelCount = 0
    @Published var showHeadRegion = false
    @Published var headPolygonView: [CGPoint] = []
    @Published private(set) var frameLayout = CameraFrameLayout(
        bufferWidth: 480,
        bufferHeight: 640,
        orientation: .leftMirrored
    )
    @Published private(set) var processedImage: CGImage?

    let cameraManager = CameraSessionManager()

    private let landmarkerService: FaceLandmarkerService?
    private let videoPipeline: VideoFramePipeline
    private let frameProcessor = FrameProcessor()

    private var latestLandmarks: [FaceLandmarkPoint] = []
    private var latestSampleBuffer: CMSampleBuffer?
    private var latestOrientation: UIImage.Orientation = .leftMirrored
    private let renderQueue = DispatchQueue(label: "highlight.render.queue")

    init() {
        let service = FaceLandmarkerService(computeDelegate: .cpu)
        landmarkerService = service
        videoPipeline = VideoFramePipeline(landmarkerService: service)

        cameraManager.frameDelegate = self
        service?.liveStreamDelegate = self
        if service == nil {
            statusText = "Не найдена модель face_landmarker.task в Bundle"
        } else {
            statusText = "Наведите камеру на лицо"
        }
    }

    func start() {
        cameraManager.start()
    }

    func stop() {
        cameraManager.stop()
    }

    func toggleRemoval() {
        removalEnabled.toggle()
        statusText = removalEnabled ? "Удаление засветов: вкл" : "Удаление засветов: выкл"
    }

    func toggleHeadRegion() {
        showHeadRegion.toggle()
        updateHeadOverlay()
    }

    private func updateHeadOverlay() {
        guard showHeadRegion, latestLandmarks.count > 50 else {
            headPolygonView = []
            return
        }
        let polygon = HeadRegionBuilder.headPolygon(landmarks: latestLandmarks)
        headPolygonView = polygon.map {
            LandmarkOverlayMapper.viewPoint(
                for: FaceLandmarkPoint(x: Float($0.x), y: Float($0.y), z: 0),
                viewSize: UIScreen.main.bounds.size,
                frameLayout: frameLayout
            )
        }
    }

    private func processFrame(sampleBuffer: CMSampleBuffer, orientation: UIImage.Orientation) {
        renderQueue.async { [weak self] in
            guard let self else { return }

            if self.removalEnabled, self.latestLandmarks.count > 50,
               let result = self.frameProcessor.process(
                   sampleBuffer: sampleBuffer,
                   landmarks: self.latestLandmarks,
                   orientation: orientation
               ) {
                let cgImage = self.cgImage(from: result.pixelBuffer)
                Task { @MainActor in
                    self.processedImage = cgImage
                    self.highlightPixelCount = result.highlightCount
                    self.faceDetected = result.headDetected
                    self.statusText = result.highlightCount > 0
                        ? "Засветы удалены (\(result.highlightCount) px)"
                        : "Засветы не обнаружены"
                    self.updateHeadOverlay()
                }
                return
            }

            if let cgImage = self.cgImage(from: sampleBuffer, orientation: orientation) {
                Task { @MainActor in
                    self.processedImage = cgImage
                    self.highlightPixelCount = 0
                    self.faceDetected = self.latestLandmarks.count > 50
                    self.statusText = self.faceDetected
                        ? "Лицо найдено, засветов нет"
                        : "Лицо не найдено"
                    self.updateHeadOverlay()
                }
            }
        }
    }

    private func cgImage(from pixelBuffer: CVPixelBuffer) -> CGImage? {
        let ciImage = CIImage(cvPixelBuffer: pixelBuffer)
        let context = CIContext()
        return context.createCGImage(ciImage, from: ciImage.extent)
    }

    private func cgImage(from sampleBuffer: CMSampleBuffer, orientation: UIImage.Orientation) -> CGImage? {
        guard let buffer = CMSampleBufferGetImageBuffer(sampleBuffer) else { return nil }
        let ciImage = CIImage(cvPixelBuffer: buffer).oriented(
            forExifOrientation: exifOrientation(orientation)
        )
        let context = CIContext()
        return context.createCGImage(ciImage, from: ciImage.extent)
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

    private func handleDetectionResult(_ bundle: FaceLandmarkerResultBundle?) {
        guard let result = bundle?.result,
              let rawLandmarks = result.faceLandmarks.first
        else {
            latestLandmarks = []
            faceDetected = false
            highlightPixelCount = 0
            if removalEnabled {
                statusText = "Лицо не найдено"
            }
            headPolygonView = []
            return
        }

        latestLandmarks = FaceResultMapper.landmarkPoints(from: rawLandmarks)
        faceDetected = true
        updateHeadOverlay()

        if let buffer = latestSampleBuffer {
            processFrame(sampleBuffer: buffer, orientation: latestOrientation)
        }
    }
}

extension HighlightRemovalViewModel: CameraFrameDelegate {
    nonisolated func cameraSessionManager(
        _ manager: CameraSessionManager,
        didOutput sampleBuffer: CMSampleBuffer,
        orientation: UIImage.Orientation
    ) {
        if let layout = CameraFrameLayout(sampleBuffer: sampleBuffer, orientation: orientation) {
            Task { @MainActor in
                self.frameLayout = layout
            }
        }

        latestSampleBuffer = sampleBuffer
        latestOrientation = orientation
        videoPipeline.process(sampleBuffer: sampleBuffer, orientation: orientation)

        if latestLandmarks.count > 50 {
            processFrame(sampleBuffer: sampleBuffer, orientation: orientation)
        } else {
            renderQueue.async { [weak self] in
                guard let self,
                      let cgImage = self.cgImage(from: sampleBuffer, orientation: orientation)
                else { return }
                Task { @MainActor in
                    self.processedImage = cgImage
                }
            }
        }
    }
}

extension HighlightRemovalViewModel: FaceLandmarkerServiceLiveStreamDelegate {
    nonisolated func faceLandmarkerService(
        _ faceLandmarkerService: FaceLandmarkerService,
        didFinishDetection result: FaceLandmarkerResultBundle?,
        error: Error?
    ) {
        if let error {
            Task { @MainActor in
                self.statusText = "Ошибка MediaPipe: \(error.localizedDescription)"
            }
            return
        }

        Task { @MainActor in
            self.handleDetectionResult(result)
        }
    }
}
