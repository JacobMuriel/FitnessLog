import Foundation
import SwiftData

@MainActor
final class RunRecoveryManager: ObservableObject {
    @Published private(set) var pendingSnapshot: SessionSnapshot?
    @Published private(set) var secondsRemaining: Int = 0

    private var countdownTimer: Timer?

    var hasPendingRecovery: Bool {
        pendingSnapshot != nil && secondsRemaining > 0
    }

    func registerDeleted(_ session: Session) {
        pendingSnapshot = SessionSnapshot(session: session)
        secondsRemaining = 20
        startCountdown()
    }

    func recoverIfPossible(in context: ModelContext) {
        guard let snapshot = pendingSnapshot, secondsRemaining > 0 else {
            clearPending()
            return
        }

        let restored = snapshot.makeSession()
        context.insert(restored)
        try? context.save()
        clearPending()
    }

    private func startCountdown() {
        countdownTimer?.invalidate()
        countdownTimer = Timer.scheduledTimer(withTimeInterval: 1, repeats: true) { [weak self] _ in
            Task { @MainActor in
                guard let self = self else { return }
                if self.secondsRemaining > 0 {
                    self.secondsRemaining -= 1
                }
                if self.secondsRemaining <= 0 {
                    self.clearPending()
                }
            }
        }
    }

    private func clearPending() {
        countdownTimer?.invalidate()
        countdownTimer = nil
        pendingSnapshot = nil
        secondsRemaining = 0
    }
}
