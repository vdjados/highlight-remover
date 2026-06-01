import SwiftUI

struct MainOverlayView: View {
    @ObservedObject var viewModel: HighlightRemovalViewModel

    var body: some View {
        VStack(spacing: 12) {
            Text("Highlight Remover")
                .font(.system(size: 26, weight: .bold, design: .rounded))
                .foregroundColor(.white)
                .padding(.top, 12)

            statusCapsule

            Spacer()

            HStack(spacing: 16) {
                controlButton(
                    icon: viewModel.removalEnabled ? "sparkles" : "sparkles.slash",
                    active: viewModel.removalEnabled,
                    action: { viewModel.toggleRemoval() }
                )

                controlButton(
                    icon: "person.crop.circle",
                    active: viewModel.showHeadRegion,
                    action: { viewModel.toggleHeadRegion() }
                )
            }
            .padding(.bottom, 28)
        }
    }

    private var statusCapsule: some View {
        HStack(spacing: 8) {
            Circle()
                .fill(viewModel.faceDetected ? Color.green : Color.orange)
                .frame(width: 10, height: 10)
            Text(viewModel.statusText)
                .font(.subheadline.weight(.medium))
                .lineLimit(2)
                .multilineTextAlignment(.center)
        }
        .foregroundColor(.white)
        .padding(.horizontal, 16)
        .padding(.vertical, 10)
        .background(.black.opacity(0.45), in: Capsule())
        .padding(.horizontal, 20)
    }

    private func controlButton(icon: String, active: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: icon)
                .font(.system(size: 22, weight: .semibold))
                .foregroundColor(.white)
                .frame(width: 56, height: 56)
                .background(active ? Color.black.opacity(0.65) : Color.black.opacity(0.4), in: Circle())
                .overlay {
                    if active {
                        Circle().stroke(Color.cyan.opacity(0.8), lineWidth: 2)
                    }
                }
        }
    }
}
