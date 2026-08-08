import SwiftUI

/// One meal in the journal: photo carries the card, text sits quietly underneath.
struct TimelineCard: View {
    let experience: ExperienceSnapshot
    /// Passed separately rather than carried on the snapshot: snapshots feed bulk
    /// aggregation from Phase 6, and 30 KB of image data times thousands of meals would
    /// turn a cheap in-memory pass into hundreds of megabytes.
    var thumbnailData: Data?

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            MealThumbnail(
                data: thumbnailData,
                assetReference: experience.photoReference,
                height: 240
            )
            details
        }
        .background(Color(.secondarySystemGroupedBackground))
        .clipShape(.rect(cornerRadius: 18))
        .shadow(color: .black.opacity(0.06), radius: 8, y: 2)
    }

    private var details: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack(alignment: .firstTextBaseline) {
                Text(experience.displayName)
                    .font(.headline)
                    .foregroundStyle(.primary)
                    .lineLimit(1)

                Spacer(minLength: 8)

                StarRatingView(rating: experience.rating)
            }

            Text(subtitle)
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .lineLimit(1)
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 12)
    }

    /// "Ichiran Ramen · 7:20 PM" — restaurant omitted rather than shown as a blank.
    private var subtitle: String {
        var parts: [String] = []
        if let restaurantName = experience.restaurantName, !restaurantName.isEmpty {
            parts.append(restaurantName)
        }
        parts.append(DateFormatting.timeOfDay(experience.timestamp))
        return parts.joined(separator: " · ")
    }
}

#Preview {
    TimelineCard(experience: SampleData.snapshots()[0])
        .padding()
}
