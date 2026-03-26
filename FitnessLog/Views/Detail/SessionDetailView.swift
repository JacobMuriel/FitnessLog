import SwiftUI
import SwiftData

struct SessionDetailView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss
    @EnvironmentObject private var recoveryManager: RunRecoveryManager
    @State private var showEdit = false

    @Bindable var session: Session

    var body: some View {
        List {
            Section("Overview") {
                LabeledContent("Type", value: session.activity.rawValue)
                LabeledContent("Date", value: Format.dateShort(session.date))
                LabeledContent("Duration", value: Format.duration(session.durationSeconds))

                if let r = session.rating, (1...10).contains(r) {
                    LabeledContent("Rating", value: "\(r)/10")
                }
                if let hr = session.avgHeartRateBpm, hr > 0 {
                    LabeledContent("Avg HR", value: "\(hr) bpm")
                }
                if let c = session.calories, c > 0 {
                    LabeledContent("Calories", value: "\(c) kcal")
                }

                switch session.activity {
                case .treadmill:
                    if let miles = session.distanceMiles, miles > 0 {
                        LabeledContent("Distance", value: "\(Format.decimal(miles)) mi")
                    }
                    if let pace = session.paceMinPerMile {
                        LabeledContent("Pace", value: Format.pace(pace))
                    }
                    if let mph = session.computedAvgSpeedMph, mph > 0 {
                        LabeledContent("Avg Speed", value: "\(Format.decimal(mph, places: 2)) mph")
                    }
                    if let inc = session.inclinePercent {
                        LabeledContent("Incline", value: "\(Format.decimal(inc, places: 1))%")
                    }
                case .outdoorRun:
                    if let miles = session.distanceMiles, miles > 0 {
                        LabeledContent("Distance", value: "\(Format.decimal(miles)) mi")
                    }
                    if let pace = session.paceMinPerMile {
                        LabeledContent("Pace", value: Format.pace(pace))
                    }
                    if let mph = session.computedAvgSpeedMph, mph > 0 {
                        LabeledContent("Avg Speed", value: "\(Format.decimal(mph, places: 2)) mph")
                    }
                case .bike:
                    if let w = session.avgWatts, w > 0 {
                        LabeledContent("Avg Watts", value: "\(w) W")
                    }
                    if let miles = session.distanceMiles, miles > 0 {
                        LabeledContent("Distance", value: "\(Format.decimal(miles)) mi")
                    }
                }
            }

            if session.activity == .treadmill, !session.segments.isEmpty {
                Section("Treadmill Segments") {
                    ForEach(session.segments) { seg in
                        VStack(alignment: .leading, spacing: 6) {
                            Text("\(Format.decimal(seg.speedMph, places: 2)) mph")
                                .font(.headline)
                            Text("\(Format.duration(seg.durationSeconds)) • \(Format.decimal(seg.distanceMiles, places: 2)) mi")
                                .font(.subheadline)
                                .foregroundStyle(.secondary)
                        }
                        .padding(.vertical, 4)
                    }
                }
            }

            if !session.notes.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                Section("Notes") { Text(session.notes) }
            }

            Section {
                Button(role: .destructive) {
                    recoveryManager.registerDeleted(session)
                    modelContext.delete(session)
                    try? modelContext.save()
                    dismiss()
                } label: { Text("Delete Session") }
            }
        }
        .navigationTitle("Session")
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button("Edit") { showEdit = true }
            }
        }
        .sheet(isPresented: $showEdit) {
            NavigationStack {
                SessionEditorView(mode: .edit(session), preset: .custom)
            }
        }
    }
}
