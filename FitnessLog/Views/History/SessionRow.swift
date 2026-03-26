import SwiftUI

struct SessionRow: View {
    let session: Session

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack(alignment: .firstTextBaseline) {
                Text(session.activity.rawValue)
                    .font(.headline)
                Spacer()
                Text(Format.duration(session.durationSeconds))
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }

            HStack {
                Text(Format.dateShort(session.date))
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                Spacer()
                Text(session.displayPrimaryMetric)
                    .font(.subheadline)
            }

            HStack {
                if let r = session.rating, (1...10).contains(r) {
                    Text("Rating \(r)/10")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                Spacer()
                if let c = session.calories, c > 0 {
                    Text("\(c) kcal")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }
        }
        .padding(.vertical, 4)
    }
}
