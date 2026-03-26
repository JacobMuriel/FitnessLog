import Foundation

struct TreadmillSegmentSnapshot {
    let speedMph: Double
    let durationSeconds: Int

    init(segment: TreadmillSegment) {
        self.speedMph = segment.speedMph
        self.durationSeconds = segment.durationSeconds
    }
}

struct SessionSnapshot {
    let date: Date
    let activity: ActivityType
    let durationSeconds: Int
    let avgHeartRateBpm: Int?
    let calories: Int?
    let rating: Int?
    let notes: String
    let distanceMiles: Double?
    let inclinePercent: Double?
    let avgSpeedMph: Double?
    let avgWatts: Int?
    let segments: [TreadmillSegmentSnapshot]

    init(session: Session) {
        self.date = session.date
        self.activity = session.activity
        self.durationSeconds = session.durationSeconds
        self.avgHeartRateBpm = session.avgHeartRateBpm
        self.calories = session.calories
        self.rating = session.rating
        self.notes = session.notes
        self.distanceMiles = session.distanceMiles
        self.inclinePercent = session.inclinePercent
        self.avgSpeedMph = session.avgSpeedMph
        self.avgWatts = session.avgWatts
        self.segments = session.segments.map { TreadmillSegmentSnapshot(segment: $0) }
    }

    func makeSession() -> Session {
        let rebuiltSegments = segments.map {
            TreadmillSegment(speedMph: $0.speedMph, durationSeconds: $0.durationSeconds)
        }

        let session = Session(
            date: date,
            activity: activity,
            durationSeconds: durationSeconds,
            avgHeartRateBpm: avgHeartRateBpm,
            calories: calories,
            rating: rating,
            notes: notes,
            distanceMiles: distanceMiles,
            inclinePercent: inclinePercent,
            avgSpeedMph: avgSpeedMph,
            avgWatts: avgWatts,
            segments: []
        )

        for segment in rebuiltSegments {
            segment.session = session
            session.segments.append(segment)
        }

        return session
    }
}
