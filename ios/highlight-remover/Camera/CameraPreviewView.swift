import AVFoundation
import SwiftUI
import UIKit

struct CameraPreviewView: UIViewRepresentable {
    let session: AVCaptureSession
    var landmarks: [FaceLandmarkPoint] = []
    var frameLayout: CameraFrameLayout
    var isMirrored: Bool = true

    func makeUIView(context: Context) -> CameraPreviewUIView {
        let view = CameraPreviewUIView()
        view.attachSession(session, isMirrored: isMirrored)
        return view
    }

    func updateUIView(_ uiView: CameraPreviewUIView, context: Context) {
        uiView.attachSession(session, isMirrored: isMirrored)
        uiView.updateLandmarks(landmarks, frameLayout: frameLayout)
    }
}

final class CameraPreviewUIView: UIView {
    override class var layerClass: AnyClass {
        AVCaptureVideoPreviewLayer.self
    }

    var videoPreviewLayer: AVCaptureVideoPreviewLayer {
        layer as! AVCaptureVideoPreviewLayer
    }

    private let lineOverlayLayer = CAShapeLayer()
    private let dotOverlayLayer = CAShapeLayer()
    private let highlightOverlayLayer = CAShapeLayer()

    private var latestLandmarks: [FaceLandmarkPoint] = []
    private var latestFrameLayout: CameraFrameLayout?

    override init(frame: CGRect) {
        super.init(frame: frame)
        setupOverlayLayers()
    }

    required init?(coder: NSCoder) {
        super.init(coder: coder)
        setupOverlayLayers()
    }

    private func setupOverlayLayers() {
        lineOverlayLayer.fillColor = UIColor.clear.cgColor
        lineOverlayLayer.strokeColor = UIColor.cyan.withAlphaComponent(0.75).cgColor
        lineOverlayLayer.lineWidth = 1.2
        lineOverlayLayer.lineJoin = .round

        dotOverlayLayer.fillColor = UIColor.white.withAlphaComponent(0.9).cgColor
        dotOverlayLayer.strokeColor = UIColor.clear.cgColor

        highlightOverlayLayer.fillColor = UIColor.systemYellow.cgColor
        highlightOverlayLayer.strokeColor = UIColor.clear.cgColor

        [lineOverlayLayer, dotOverlayLayer, highlightOverlayLayer].forEach { layer.addSublayer($0) }
    }

    func attachSession(_ session: AVCaptureSession, isMirrored: Bool) {
        if videoPreviewLayer.session !== session {
            videoPreviewLayer.session = session
        }
        videoPreviewLayer.videoGravity = .resizeAspectFill

        guard let connection = videoPreviewLayer.connection else { return }
        if #available(iOS 17.0, *) {
            if connection.isVideoRotationAngleSupported(90) {
                connection.videoRotationAngle = 90
            }
        } else if connection.isVideoOrientationSupported {
            connection.videoOrientation = .portrait
        }
        if connection.isVideoMirroringSupported {
            connection.automaticallyAdjustsVideoMirroring = false
            connection.isVideoMirrored = isMirrored
        }
    }

    func updateLandmarks(_ landmarks: [FaceLandmarkPoint], frameLayout: CameraFrameLayout) {
        latestLandmarks = landmarks
        latestFrameLayout = frameLayout
        redrawLandmarksIfNeeded()
    }

    private func redrawLandmarksIfNeeded() {
        guard let frameLayout = latestFrameLayout else {
            clearOverlays()
            return
        }

        let landmarks = latestLandmarks
        guard landmarks.count >= 10, bounds.width > 0, bounds.height > 0 else {
            clearOverlays()
            return
        }

        let viewSize = bounds.size
        var screenPoints: [CGPoint] = []
        screenPoints.reserveCapacity(landmarks.count)

        for landmark in landmarks {
            screenPoints.append(
                LandmarkOverlayMapper.viewPoint(
                    for: landmark,
                    viewSize: viewSize,
                    frameLayout: frameLayout
                )
            )
        }

        let linePath = UIBezierPath()
        for (start, end) in FaceMeshConnections.allEdges {
            guard start < screenPoints.count, end < screenPoints.count else { continue }
            linePath.move(to: screenPoints[start])
            linePath.addLine(to: screenPoints[end])
        }
        lineOverlayLayer.path = linePath.cgPath

        let dotPath = UIBezierPath()
        let highlightPath = UIBezierPath()

        for (index, point) in screenPoints.enumerated() {
            let isHighlight = FaceMeshConnections.highlightedIndices.contains(index)
            let radius: CGFloat = isHighlight ? 3.5 : 2
            let path = isHighlight ? highlightPath : dotPath
            path.move(to: CGPoint(x: point.x + radius, y: point.y))
            path.addArc(
                withCenter: point,
                radius: radius,
                startAngle: 0,
                endAngle: CGFloat.pi * 2,
                clockwise: true
            )
        }

        dotOverlayLayer.path = dotPath.cgPath
        highlightOverlayLayer.path = highlightPath.cgPath
    }

    private func clearOverlays() {
        lineOverlayLayer.path = nil
        dotOverlayLayer.path = nil
        highlightOverlayLayer.path = nil
    }

    override func layoutSubviews() {
        super.layoutSubviews()
        videoPreviewLayer.frame = bounds
        let overlayFrame = bounds
        lineOverlayLayer.frame = overlayFrame
        dotOverlayLayer.frame = overlayFrame
        highlightOverlayLayer.frame = overlayFrame
        redrawLandmarksIfNeeded()
    }
}
