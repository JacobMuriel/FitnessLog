import SwiftUI
import SwiftData

struct HistoryView: View {
    @Environment(\.modelContext) private var modelContext
    @EnvironmentObject private var recoveryManager: RunRecoveryManager

    @State private var filter: ActivityFilter = .all
    @State private var showAdd = false
    @State private var showOutdoorRun = false

    @Query(sort: \Session.date, order: .reverse) private var sessions: [Session]

    private var filtered: [Session] {
        switch filter {
        case .all: return sessions
        case .treadmill: return sessions.filter { $0.activity == .treadmill }
        case .bike: return sessions.filter { $0.activity == .bike }
        case .outdoorRun: return sessions.filter { $0.activity == .outdoorRun }
        }
    }

    var body: some View {
        List {
            if recoveryManager.hasPendingRecovery {
                Section {
                    HStack {
                        Image(systemName: "iphone.radiowaves.left.and.right")
                            .foregroundStyle(.orange)
                        Text("Run deleted. Shake to recover (\(recoveryManager.secondsRemaining)s)")
                            .font(.subheadline)
                    }
                }
            }

            Section {
                Picker("Filter", selection: $filter) {
                    ForEach(ActivityFilter.allCases) { f in
                        Text(f.title).tag(f)
                    }
                }
                .pickerStyle(.segmented)
            }

            Section {
                if filtered.isEmpty {
                    ContentUnavailableView(
                        "No sessions",
                        systemImage: "figure.run",
                        description: Text("Tap + for an entry or Outdoor for GPS run tracking.")
                    )
                } else {
                    ForEach(filtered) { s in
                        NavigationLink {
                            SessionDetailView(session: s)
                        } label: {
                            SessionRow(session: s)
                        }
                    }
                    .onDelete(perform: delete)
                }
            }
        }
        .navigationTitle("Fitness Log")
        .toolbar {
            ToolbarItem(placement: .topBarLeading) {
                Button {
                    showOutdoorRun = true
                } label: {
                    Label("Outdoor", systemImage: "location.fill")
                }
            }
            ToolbarItem(placement: .topBarTrailing) {
                Button { showAdd = true } label: { Image(systemName: "plus") }
            }
        }
        .sheet(isPresented: $showAdd) {
            NavigationStack {
                SessionEditorView(mode: .create, preset: .custom)
            }
        }
        .sheet(isPresented: $showOutdoorRun) {
            NavigationStack {
                OutdoorRunView()
            }
        }
    }

    private func delete(at offsets: IndexSet) {
        for index in offsets {
            let session = filtered[index]
            recoveryManager.registerDeleted(session)
            modelContext.delete(session)
        }
        try? modelContext.save()
    }
}
