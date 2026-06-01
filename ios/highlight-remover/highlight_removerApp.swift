import SwiftUI

@main
struct HighlightRemoverApp: App {
    var body: some Scene {
        WindowGroup {
            HighlightRemoverContentView()
        }
    }
}

struct HighlightRemoverContentView: View {
    @StateObject private var viewModel = HighlightRemovalViewModel()

    var body: some View {
        ZStack {
            ProcessedCameraPreviewView(viewModel: viewModel)
                .ignoresSafeArea()

            LinearGradient(
                colors: [Color.black.opacity(0.4), Color.clear, Color.black.opacity(0.35)],
                startPoint: .top,
                endPoint: .bottom
            )
            .ignoresSafeArea()

            MainOverlayView(viewModel: viewModel)
        }
        .onAppear { viewModel.start() }
        .onDisappear { viewModel.stop() }
    }
}
