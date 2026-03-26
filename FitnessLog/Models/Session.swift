import Foundation
import SwiftData

@Model
final class Session {
    var id: UUID
    var date: Date
    var activityRaw: String

    var durationSeconds: Int

    var avgHeartRateBpm: Int?
    var calories: Int?
    var rating: Int?
    var notes: String

    var distanceMiles: Double?
    var inclinePercent: Double?
    var avgSpeedMph: Double?

    var avgWatts: Int?

    @Relationship(deleteRule: .cascade, inverse: \TreadmillSegment.session)
    var segments: [TreadmillSegment]

    init(
        date: Date = Date(),
        activity: ActivityType,
        durationSeconds: Int,
        avgHeartRateBpm: Int? = nil,
        calories: Int? = nil,
        rating: Int? = nil,
        notes: String = "",
        distanceMiles: Double? = nil,
        inclinePercent: Double? = nil,
        avgSpeedMph: Double? = nil,
        avgWatts: Int? = nil,
        segments: [TreadmillSegment] = []
    ) {
        self.id = UUID()
        self.date = date
        self.activityRaw = activity.rawValue
        self.durationSeconds = durationSeconds
        self.avgHeartRateBpm = avgHeartRateBpm
        self.calories = calories
        self.rating = rating
        self.notes = notes
        self.distanceMiles = distanceMiles
        self.inclinePercent = inclinePercent
        self.avgSpeedMph = avgSpeedMph
        self.avgWatts = avgWatts
        self.segments = segments
    }

    var activity: ActivityType {
        get { ActivityType(rawValue: activityRaw) ?? .treadmill }
        set { activityRaw = newValue.rawValue }
    }

    var paceMinPerMile: Double? {
        guard let miles = distanceMiles, miles > 0 else { return nil }
        return (Double(durationSeconds) / 60.0) / miles
    }

    var computedAvgSpeedMph: Double? {
        if let mph = avgSpeedMph, mph > 0 { return mph }
        guard let miles = distanceMiles, miles > 0, durationSeconds > 0 else { return nil }
        let hours = Double(durationSeconds) / 3600.0
        guard hours > 0 else { return nil }
        return miles / hours
    }

    var displayPrimaryMetric: String {
        switch activity {
        case .treadmill, .outdoorRun:
            if let p = paceMinPerMile {
                return Format.pace(p)
            } else if let mph = computedAvgSpeedMph, mph > 0 {
                return "\(Format.decimal(mph, places: 2)) mph"
            } else if let miles = distanceMiles, miles > 0 {
                return "\(Format.decimal(miles)) mi"
            } else {
                return "—"
            }
        case .bike:
            if let w = avgWatts, w > 0 {
                return "\(w) W"
            } else {
                return "—"
            }
        }
    }
}

@Model
final class TreadmillSegment {
    var id: UUID
    var session: Session?

    var speedMph: Double
    var durationSeconds: Int

    init(speedMph: Double, durationSeconds: Int, session: Session? = nil) {
        self.id = UUID()
        self.speedMph = speedMph
        self.durationSeconds = durationSeconds
        self.session = session
    }

    var distanceMiles: Double {
        Double(durationSeconds) / 3600.0 * speedMph
    }
}
