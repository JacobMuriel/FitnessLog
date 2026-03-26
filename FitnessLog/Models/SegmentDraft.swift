import Foundation

struct SegmentDraft: Identifiable {
    let id = UUID()
    var speedMph: String
    var minutes: String
    var seconds: String

    func parseDurationSeconds() -> Int? {
        let m = Int(minutes.trimmingCharacters(in: .whitespacesAndNewlines)) ?? 0
        let s = Int(seconds.trimmingCharacters(in: .whitespacesAndNewlines)) ?? 0
        if m == 0 && s == 0 { return nil }
        if m < 0 || s < 0 || s > 59 { return nil }
        return m * 60 + s
    }
}
