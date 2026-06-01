import SwiftUI
import UIKit

struct ProcessedCameraPreviewView: UIViewRepresentable {
    @ObservedObject var viewModel: HighlightRemovalViewModel

    func makeUIView(context: Context) -> ProcessedPreviewUIView {
        ProcessedPreviewUIView()
    }

    func updateUIView(_ uiView: ProcessedPreviewUIView, context: Context) {
        uiView.update(image: viewModel.processedImage)
        uiView.updateHeadPolygon(
            viewModel.showHeadRegion ? viewModel.headPolygonView : [],
            enabled: viewModel.showHeadRegion
        )
    }
}

final class ProcessedPreviewUIView: UIView {
    private let imageView = UIImageView()
    private let polygonLayer = CAShapeLayer()

    override init(frame: CGRect) {
        super.init(frame: frame)
        backgroundColor = .black
        imageView.contentMode = .scaleAspectFill
        imageView.clipsToBounds = true
        addSubview(imageView)

        polygonLayer.fillColor = UIColor.systemYellow.withAlphaComponent(0.15).cgColor
        polygonLayer.strokeColor = UIColor.systemYellow.withAlphaComponent(0.85).cgColor
        polygonLayer.lineWidth = 2
        layer.addSublayer(polygonLayer)
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    func update(image: CGImage?) {
        if let image {
            imageView.image = UIImage(cgImage: image)
        }
    }

    func updateHeadPolygon(_ points: [CGPoint], enabled: Bool) {
        guard enabled, points.count >= 3 else {
            polygonLayer.path = nil
            return
        }
        let path = UIBezierPath()
        path.move(to: points[0])
        for point in points.dropFirst() {
            path.addLine(to: point)
        }
        path.close()
        polygonLayer.path = path.cgPath
    }

    override func layoutSubviews() {
        super.layoutSubviews()
        imageView.frame = bounds
        polygonLayer.frame = bounds
    }
}
