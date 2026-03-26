import Foundation

enum ActivityType: String, CaseIterable, Identifiable, Codable {
    case treadmill = "Treadmill"
    case bike = "Bike"
    case outdoorRun = "Outdoor Run"

    var id: String { rawValue }
}

enum ActivityFilter: String, CaseIterable, Identifiable {
    case all, treadmill, bike, outdoorRun

    var id: String { rawValue }

    var title: String {
        switch self {
        case .all: return "All"
        case .treadmill: return "Treadmill"
        case .bike: return "Bike"
        case .outdoorRun: return "Outdoor"
        }
    }
}
