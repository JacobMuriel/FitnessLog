import SwiftUI
import SwiftData

@main
struct FitnessLogApp: App {
    @StateObject private var recoveryManager = RunRecoveryManager()

    var body: some Scene {
        WindowGroup {
            RootView()
                .environmentObject(recoveryManager)
                .modifier(ShakeToRecoverModifier())
        }
        .modelContainer(for: [Session.self, TreadmillSegment.self])
    }
}
