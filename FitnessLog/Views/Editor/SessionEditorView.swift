import SwiftUI
import SwiftData

enum EditorMode {
    case create
    case edit(Session)
}

enum EditorPreset {
    case custom
    case template(SessionTemplate)
}

struct SessionEditorView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss

    let mode: EditorMode
    let preset: EditorPreset

    @State private var activity: ActivityType = .treadmill
    @State private var date: Date = Date()

    @State private var durationMinutes: String = ""
    @State private var durationSeconds: String = ""

    @State private var rating: Int = 0
    @State private var avgHR: String = ""
    @State private var calories: String = ""
    @State private var notes: String = ""

    @State private var distanceMiles: String = ""
    @State private var inclinePercent: String = ""
    @State private var avgSpeedMph: String = ""
    @State private var addSegments: Bool = false
    @State private var segments: [SegmentDraft] = []

    @State private var avgWatts: String = ""

    @State private var showInvalidAlert = false
    @State private var invalidMessage = "Please check your inputs."

    private var navTitle: String {
        switch mode {
        case .create: return "Add Session"
        case .edit: return "Edit Session"
        }
    }

    var body: some View {
        Form {
            Section("Basics") {
                Picker("Activity", selection: $activity) {
                    ForEach(ActivityType.allCases) { t in
                        Text(t.rawValue).tag(t)
                    }
                }

                DatePicker("Date", selection: $date)

                HStack {
                    Text("Duration")
                    Spacer()
                    TextField("min", text: $durationMinutes)
                        .keyboardType(.numberPad)
                        .multilineTextAlignment(.trailing)
                        .frame(width: 64)
                    Text(":").foregroundStyle(.secondary)
                    TextField("sec", text: $durationSeconds)
                        .keyboardType(.numberPad)
                        .multilineTextAlignment(.trailing)
                        .frame(width: 64)
                }
            }

            switch activity {
            case .treadmill:
                treadmillSection
            case .bike:
                bikeSection
            case .outdoorRun:
                outdoorRunSection
            }

            Section("How was it?") {
                Picker("Rating (optional)", selection: $rating) {
                    Text("—").tag(0)
                    ForEach(1...10, id: \.self) { v in
                        Text("\(v)").tag(v)
                    }
                }
            }

            Section("Other") {
                TextField("Avg HR (bpm)", text: $avgHR)
                    .keyboardType(.numberPad)

                TextField("Calories (optional)", text: $calories)
                    .keyboardType(.numberPad)

                TextField("Notes", text: $notes, axis: .vertical)
                    .lineLimit(3...8)
            }
        }
        .navigationTitle(navTitle)
        .toolbar {
            ToolbarItem(placement: .topBarLeading) { Button("Cancel") { dismiss() } }
            ToolbarItem(placement: .topBarTrailing) { Button("Save") { save() } }
        }
        .onAppear { load() }
        .alert("Invalid input", isPresented: $showInvalidAlert) {
            Button("OK", role: .cancel) {}
        } message: {
            Text(invalidMessage)
        }
    }

    private var treadmillSection: some View {
        Section("Treadmill") {
            TextField("Distance (miles)", text: $distanceMiles)
                .keyboardType(.decimalPad)

            TextField("Avg Speed (mph) (optional)", text: $avgSpeedMph)
                .keyboardType(.decimalPad)

            TextField("Incline (%) (optional)", text: $inclinePercent)
                .keyboardType(.decimalPad)

            Toggle("Add speed segments", isOn: $addSegments)

            if addSegments {
                ForEach($segments) { $seg in
                    VStack(alignment: .leading, spacing: 8) {
                        HStack {
                            Text("Speed (mph)")
                            Spacer()
                            TextField("e.g. 6.5", text: $seg.speedMph)
                                .keyboardType(.decimalPad)
                                .multilineTextAlignment(.trailing)
                                .frame(width: 96)
                        }

                        HStack {
                            Text("Duration")
                            Spacer()
                            TextField("min", text: $seg.minutes)
                                .keyboardType(.numberPad)
                                .multilineTextAlignment(.trailing)
                                .frame(width: 64)
                            Text(":").foregroundStyle(.secondary)
                            TextField("sec", text: $seg.seconds)
                                .keyboardType(.numberPad)
                                .multilineTextAlignment(.trailing)
                                .frame(width: 64)
                        }
                    }
                    .padding(.vertical, 6)
                }
                .onDelete { offsets in
                    segments.remove(atOffsets: offsets)
                }

                Button {
                    segments.append(.init(speedMph: "", minutes: "", seconds: ""))
                } label: {
                    Label("Add Segment", systemImage: "plus")
                }
            }
        }
    }

    private var bikeSection: some View {
        Section("Bike") {
            TextField("Avg Watts", text: $avgWatts)
                .keyboardType(.numberPad)

            TextField("Distance (miles) (optional)", text: $distanceMiles)
                .keyboardType(.decimalPad)
        }
    }

    private var outdoorRunSection: some View {
        Section("Outdoor Run") {
            TextField("Distance (miles)", text: $distanceMiles)
                .keyboardType(.decimalPad)
        }
    }

    private func load() {
        switch mode {
        case .edit(let existing):
            activity = existing.activity
            date = existing.date

            let total = existing.durationSeconds
            durationMinutes = "\(total / 60)"
            durationSeconds = String(format: "%02d", total % 60)

            if let r = existing.rating, (1...10).contains(r) { rating = r }
            if let hr = existing.avgHeartRateBpm { avgHR = "\(hr)" }
            if let c = existing.calories { calories = "\(c)" }
            notes = existing.notes

            if let miles = existing.distanceMiles { distanceMiles = Format.decimal(miles, places: 3) }
            if let inc = existing.inclinePercent { inclinePercent = Format.decimal(inc, places: 1) }
            if let mph = existing.avgSpeedMph { avgSpeedMph = Format.decimal(mph, places: 2) }
            if let w = existing.avgWatts { avgWatts = "\(w)" }

            if existing.activity == .treadmill, !existing.segments.isEmpty {
                addSegments = true
                segments = existing.segments.map { seg in
                    SegmentDraft(
                        speedMph: Format.decimal(seg.speedMph, places: 2),
                        minutes: "\(seg.durationSeconds / 60)",
                        seconds: String(format: "%02d", seg.durationSeconds % 60)
                    )
                }
            } else {
                addSegments = false
                segments = []
            }

        case .create:
            applyPreset(preset)
        }
    }

    private func applyPreset(_ preset: EditorPreset) {
        date = Date()
        rating = 0
        avgHR = ""
        calories = ""
        notes = ""

        switch preset {
        case .custom:
            activity = .treadmill
            durationMinutes = ""
            durationSeconds = ""
            distanceMiles = ""
            inclinePercent = ""
            avgSpeedMph = ""
            avgWatts = ""
            addSegments = false
            segments = []

        case .template(let t):
            activity = t.activity

            let total = t.defaultDurationSeconds
            durationMinutes = "\(total / 60)"
            durationSeconds = String(format: "%02d", total % 60)

            if let d = t.defaultDistanceMiles {
                distanceMiles = Format.decimal(d, places: 3)
            } else {
                distanceMiles = ""
            }

            inclinePercent = ""
            avgSpeedMph = t.defaultAvgSpeedMph.map { Format.decimal($0, places: 2) } ?? ""
            avgWatts = t.defaultAvgWatts.map { "\($0)" } ?? ""

            addSegments = t.usesSegmentsByDefault
            segments = t.defaultSegments
        }
    }

    private func save() {
        guard let totalSeconds = parseDurationSeconds() else {
            invalid("Duration is required.")
            return
        }

        let parsedAvgHR = parseInt(avgHR)
        let parsedCalories = parseInt(calories)
        let parsedRating: Int? = (1...10).contains(rating) ? rating : nil

        let parsedDistance = parseDouble(distanceMiles)
        let parsedIncline = parseDouble(inclinePercent)
        let parsedAvgSpeed = parseDouble(avgSpeedMph)
        let parsedWatts = parseInt(avgWatts)

        let newSegments: [TreadmillSegment] = {
            guard activity == .treadmill, addSegments else { return [] }
            var out: [TreadmillSegment] = []
            for (i, draft) in segments.enumerated() {
                guard let mph = parseDouble(draft.speedMph), mph > 0 else {
                    invalid("Segment \(i + 1): speed is required and must be > 0.")
                    return []
                }
                guard let segSeconds = draft.parseDurationSeconds(), segSeconds > 0 else {
                    invalid("Segment \(i + 1): duration is required.")
                    return []
                }
                out.append(TreadmillSegment(speedMph: mph, durationSeconds: segSeconds))
            }
            return out
        }()

        if showInvalidAlert { return }

        switch mode {
        case .create:
            let s = Session(
                date: date,
                activity: activity,
                durationSeconds: totalSeconds,
                avgHeartRateBpm: parsedAvgHR,
                calories: parsedCalories,
                rating: parsedRating,
                notes: notes.trimmingCharacters(in: .whitespacesAndNewlines),
                distanceMiles: parsedDistance,
                inclinePercent: activity == .treadmill ? parsedIncline : nil,
                avgSpeedMph: activity == .treadmill ? parsedAvgSpeed : nil,
                avgWatts: activity == .bike ? parsedWatts : nil,
                segments: []
            )

            if activity == .treadmill, addSegments {
                for seg in newSegments {
                    seg.session = s
                    s.segments.append(seg)
                }
            }

            modelContext.insert(s)
            try? modelContext.save()
            dismiss()

        case .edit(let existing):
            existing.activity = activity
            existing.date = date
            existing.durationSeconds = totalSeconds
            existing.avgHeartRateBpm = parsedAvgHR
            existing.calories = parsedCalories
            existing.rating = parsedRating
            existing.notes = notes.trimmingCharacters(in: .whitespacesAndNewlines)

            existing.distanceMiles = parsedDistance

            if activity == .treadmill {
                existing.inclinePercent = parsedIncline
                existing.avgSpeedMph = parsedAvgSpeed
                existing.avgWatts = nil

                existing.segments.removeAll()
                if addSegments {
                    for seg in newSegments {
                        seg.session = existing
                        existing.segments.append(seg)
                    }
                }
            } else if activity == .bike {
                existing.avgWatts = parsedWatts
                existing.inclinePercent = nil
                existing.avgSpeedMph = nil
                existing.segments.removeAll()
            } else {
                existing.avgWatts = nil
                existing.inclinePercent = nil
                existing.avgSpeedMph = nil
                existing.segments.removeAll()
            }

            try? modelContext.save()
            dismiss()
        }
    }

    private func parseDurationSeconds() -> Int? {
        let m = parseInt(durationMinutes) ?? 0
        let s = parseInt(durationSeconds) ?? 0
        if m == 0 && s == 0 { return nil }
        if m < 0 || s < 0 || s > 59 { return nil }
        return m * 60 + s
    }

    private func parseInt(_ text: String) -> Int? {
        let t = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !t.isEmpty else { return nil }
        return Int(t)
    }

    private func parseDouble(_ text: String) -> Double? {
        let t = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !t.isEmpty else { return nil }
        return Double(t)
    }

    private func invalid(_ message: String) {
        invalidMessage = message
        showInvalidAlert = true
    }
}
