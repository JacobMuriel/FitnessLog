import Foundation

enum SessionTemplate: String, CaseIterable, Identifiable {
    case treadmillEasy = "Treadmill – Easy"
    case treadmillIntervals = "Treadmill – Intervals"
    case bikeSteady = "Bike – Steady"

    var id: String { rawValue }

    var activity: ActivityType {
        switch self {
        case .treadmillEasy, .treadmillIntervals: return .treadmill
        case .bikeSteady: return .bike
        }
    }

    var defaultDurationSeconds: Int {
        switch self {
        case .treadmillEasy: return 30 * 60
        case .treadmillIntervals: return 25 * 60
        case .bikeSteady: return 30 * 60
        }
    }

    var defaultDistanceMiles: Double? {
        switch self {
        case .treadmillEasy: return 3.0
        case .treadmillIntervals: return nil
        case .bikeSteady: return nil
        }
    }

    var defaultAvgWatts: Int? {
        switch self {
        case .bikeSteady: return 160
        default: return nil
        }
    }

    var defaultAvgSpeedMph: Double? {
        switch self {
        case .treadmillEasy: return 6.0
        case .treadmillIntervals: return nil
        default: return nil
        }
    }

    var defaultSegments: [SegmentDraft] {
        switch self {
        case .treadmillIntervals:
            return [
                .init(speedMph: "3.5", minutes: "5", seconds: "00"),
                .init(speedMph: "8.5", minutes: "1", seconds: "00"),
                .init(speedMph: "4.5", minutes: "1", seconds: "00"),
                .init(speedMph: "8.5", minutes: "1", seconds: "00"),
                .init(speedMph: "4.5", minutes: "1", seconds: "00"),
                .init(speedMph: "8.5", minutes: "1", seconds: "00"),
                .init(speedMph: "4.5", minutes: "1", seconds: "00"),
                .init(speedMph: "8.5", minutes: "1", seconds: "00"),
                .init(speedMph: "4.5", minutes: "1", seconds: "00"),
                .init(speedMph: "8.5", minutes: "1", seconds: "00"),
                .init(speedMph: "4.5", minutes: "1", seconds: "00"),
                .init(speedMph: "3.5", minutes: "5", seconds: "00")
            ]
        default:
            return []
        }
    }

    var usesSegmentsByDefault: Bool {
        self == .treadmillIntervals
    }
}
