import SwiftUI
import SwiftData

private struct ShakeCaptureView: UIViewControllerRepresentable {
    let onShake: () -> Void

    func makeUIViewController(context: Context) -> ShakeCaptureViewController {
        let vc = ShakeCaptureViewController()
        vc.onShake = onShake
        return vc
    }

    func updateUIViewController(_ uiViewController: ShakeCaptureViewController, context: Context) {
        uiViewController.onShake = onShake
    }
}

private final class ShakeCaptureViewController: UIViewController {
    var onShake: (() -> Void)?

    override var canBecomeFirstResponder: Bool { true }

    override func viewDidAppear(_ animated: Bool) {
        super.viewDidAppear(animated)
        becomeFirstResponder()
    }

    override func motionEnded(_ motion: UIEvent.EventSubtype, with event: UIEvent?) {
        guard motion == .motionShake else { return }
        onShake?()
    }
}

struct ShakeToRecoverModifier: ViewModifier {
    @Environment(\.modelContext) private var modelContext
    @EnvironmentObject private var recoveryManager: RunRecoveryManager

    func body(content: Content) -> some View {
        content
            .background(
                ShakeCaptureView {
                    recoveryManager.recoverIfPossible(in: modelContext)
                }
                .frame(width: 0, height: 0)
                .allowsHitTesting(false)
            )
    }
}
