import SwiftUI
import SwiftData
import Charts

struct RunPoint: Identifiable {
    let id = UUID()
    let date: Date
    let value: Double
}

struct StatsView: View {
    @Query(sort: \Session.date, order: .reverse) private var allSessions: [Session]
    @State private var lastCount: Int = 10

    private let countOptions: [Int] = [5, 10, 20, 50]

    private var runSessionsWithDistance: [Session] {
        allSessions.filter {
            ($0.activity == .treadmill || $0.activity == .outdoorRun) &&
            ($0.distanceMiles ?? 0) > 0 &&
            $0.durationSeconds > 0
        }
    }

    private var limitedRunsNewestFirst: [Session] {
        let runs = runSessionsWithDistance
        if lastCount <= 0 { return runs }
        return Array(runs.prefix(lastCount))
    }

    private var limitedRunsOldestFirst: [Session] {
        limitedRunsNewestFirst.reversed()
    }

    private var distancePerMinutePoints: [RunPoint] {
        limitedRunsOldestFirst.compactMap { s in
            guard let miles = s.distanceMiles, miles > 0, s.durationSeconds > 0 else { return nil }
            let minutes = Double(s.durationSeconds) / 60.0
            guard minutes > 0 else { return nil }
            let miPerMin = miles / minutes
            return RunPoint(date: s.date, value: miPerMin)
        }
    }

    private var distancePoints: [RunPoint] {
        limitedRunsOldestFirst.compactMap { s in
            guard let miles = s.distanceMiles, miles > 0 else { return nil }
            return RunPoint(date: s.date, value: miles)
        }
    }

    var body: some View {
        List {
            Section {
                HStack {
                    Text("Last _ Runs")
                    Spacer()
                    Picker("", selection: $lastCount) {
                        ForEach(countOptions, id: \.self) { n in
                            Text("\(n)").tag(n)
                        }
                    }
                    .pickerStyle(.menu)
                }
            }

            Section("Runs – Distance per minute (mi/min)") {
                if distancePerMinutePoints.isEmpty {
                    Text("No runs with distance + duration yet.")
                        .foregroundStyle(.secondary)
                } else {
                    Chart(distancePerMinutePoints) { p in
                        LineMark(
                            x: .value("Date", p.date),
                            y: .value("mi/min", p.value)
                        )
                        PointMark(
                            x: .value("Date", p.date),
                            y: .value("mi/min", p.value)
                        )
                    }
                    .frame(height: 220)
                }
            }

            Section("Runs – Distance per run (miles)") {
                if distancePoints.isEmpty {
                    Text("No distance data yet.")
                        .foregroundStyle(.secondary)
                } else {
                    Chart(distancePoints) { p in
                        LineMark(
                            x: .value("Date", p.date),
                            y: .value("Miles", p.value)
                        )
                        PointMark(
                            x: .value("Date", p.date),
                            y: .value("Miles", p.value)
                        )
                    }
                    .frame(height: 220)
                }
            }
        }
        .navigationTitle("Stats")
    }
}
