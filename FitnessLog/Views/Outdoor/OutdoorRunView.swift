import SwiftUI
import SwiftData
import CoreLocation

struct OutdoorRunView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var modelContext
    @Environment(\.scenePhase) private var scenePhase
    @StateObject private var tracker = OutdoorRunTracker()

    @State private var showPermissionAlert = false
    @State private var showDiscardConfirm = false

    private var distanceMiles: Double {
        tracker.distanceMeters / 1609.344
    }

    private var pace: String {
        guard distanceMiles > 0 else { return "—" }
        let minPerMile = Double(tracker.elapsedSeconds) / 60.0 / distanceMiles
        return Format.pace(minPerMile)
    }

    var body: some View {
        VStack(spacing: 20) {
            VStack(spacing: 8) {
                Text("Outdoor Run")
                    .font(.title2.bold())
                Text("Distance and time use your device location.")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
                if tracker.state != .idle {
                    Text("Locking your phone will keep tracking active.")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
            }

            GroupBox {
                VStack(spacing: 12) {
                    metricRow(title: "Time", value: Format.duration(tracker.elapsedSeconds))
                    metricRow(title: "Distance", value: "\(Format.decimal(distanceMiles, places: 2)) mi")
                    metricRow(title: "Pace", value: pace)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }

            Spacer()

            controls
        }
        .padding()
        .navigationTitle("Outdoor Run")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarLeading) {
                Button("Close") {
                    if tracker.elapsedSeconds > 0 || tracker.distanceMeters > 0 {
                        showDiscardConfirm = true
                    } else {
                        tracker.reset()
                        dismiss()
                    }
                }
            }
        }
        .confirmationDialog("Discard this run?", isPresented: $showDiscardConfirm, titleVisibility: .visible) {
            Button("Discard Run", role: .destructive) {
                tracker.reset()
                dismiss()
            }
            Button("Keep Tracking", role: .cancel) {}
        }
        .alert("Location Access Needed", isPresented: $showPermissionAlert) {
            Button("OK", role: .cancel) {}
        } message: {
            Text("Enable location access for FitnessLog in Settings to track outdoor runs.")
        }
        .onAppear {
            tracker.requestPermission()
        }
        .onChange(of: scenePhase) { _, phase in
            if phase == .active {
                tracker.refreshElapsedTime()
            }
        }
    }

    @ViewBuilder
    private var controls: some View {
        switch tracker.state {
        case .idle:
            Button {
                tracker.start()
                if tracker.authorizationStatus == .denied || tracker.authorizationStatus == .restricted {
                    showPermissionAlert = true
                }
            } label: {
                Text("Start")
                    .frame(maxWidth: .infinity)
            }
            .buttonStyle(.borderedProminent)

        case .running:
            HStack(spacing: 12) {
                Button("Pause") {
                    tracker.pause()
                }
                .buttonStyle(.bordered)
                .frame(maxWidth: .infinity)

                Button("Stop") {
                    stopAndSave()
                }
                .buttonStyle(.borderedProminent)
                .tint(.red)
                .frame(maxWidth: .infinity)
            }

        case .paused:
            HStack(spacing: 12) {
                Button("Resume") {
                    tracker.resume()
                    if tracker.authorizationStatus == .denied || tracker.authorizationStatus == .restricted {
                        showPermissionAlert = true
                    }
                }
                .buttonStyle(.borderedProminent)
                .frame(maxWidth: .infinity)

                Button("Stop") {
                    stopAndSave()
                }
                .buttonStyle(.borderedProminent)
                .tint(.red)
                .frame(maxWidth: .infinity)
            }
        }
    }

    private func metricRow(title: String, value: String) -> some View {
        HStack {
            Text(title)
                .foregroundStyle(.secondary)
            Spacer()
            Text(value)
                .font(.title3.monospacedDigit())
        }
    }

    private func stopAndSave() {
        let summary = tracker.stop()
        guard summary.durationSeconds > 0 else {
            dismiss()
            return
        }

        let session = Session(
            date: Date(),
            activity: .outdoorRun,
            durationSeconds: summary.durationSeconds,
            notes: "Tracked outside",
            distanceMiles: summary.distanceMiles
        )

        modelContext.insert(session)
        try? modelContext.save()
        dismiss()
    }
}
