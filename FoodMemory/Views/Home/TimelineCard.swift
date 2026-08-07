import SwiftUI

/// One meal in the journal: photo carries the card, text sits quietly underneath.
struct TimelineCard: View {
    let experience: ExperienceSnapshot

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            MealPhoto(assetName: experience.photoAssetName, height: 240)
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
    TimelineCard(experience: SampleData.experiences[0])
        .padding()
}
