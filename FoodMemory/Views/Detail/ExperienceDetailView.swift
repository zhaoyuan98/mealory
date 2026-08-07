import SwiftUI

struct ExperienceDetailView: View {
    let experience: ExperienceSnapshot

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                MealPhoto(assetName: experience.photoAssetName, height: 320)

                VStack(alignment: .leading, spacing: 16) {
                    header
                    Divider()
                    facts
                    feedbackSection
                    tagsSection
                }
                .padding(.horizontal, 20)
            }
            .padding(.bottom, 40)
        }
        .navigationTitle(experience.displayName)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                // Editing lands at M2, once there is a real store behind the screen.
                Button("Edit") {}
                    .disabled(true)
            }
        }
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(experience.displayName)
                .font(.title2.weight(.semibold))
            StarRatingView(rating: experience.rating, size: 16)
        }
    }

    private var facts: some View {
        VStack(alignment: .leading, spacing: 12) {
            if let restaurantName = experience.restaurantName, !restaurantName.isEmpty {
                factRow(label: "Restaurant", value: restaurantName, systemImage: "storefront")
            }
            factRow(
                label: "When",
                value: DateFormatting.fullTimestamp(experience.timestamp),
                systemImage: "clock"
            )
            if let mealType = experience.mealType {
                factRow(
                    label: "Meal",
                    value: mealType.displayName,
                    systemImage: mealType.systemImageName
                )
            }
            if let cuisine = experience.cuisine {
                factRow(label: "Cuisine", value: cuisine, systemImage: "globe")
            }
            if let category = experience.category {
                factRow(label: "Category", value: category, systemImage: "square.grid.2x2")
            }
            if let coordinate = experience.coordinate {
                factRow(
                    label: "Location",
                    value: formatted(coordinate),
                    systemImage: "mappin.and.ellipse"
                )
            }
        }
    }

    @ViewBuilder
    private var feedbackSection: some View {
        if let feedback = experience.feedback, !feedback.isEmpty {
            VStack(alignment: .leading, spacing: 6) {
                Text("Notes")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(.secondary)
                Text(feedback)
                    .font(.body)
            }
        }
    }

    @ViewBuilder
    private var tagsSection: some View {
        if !experience.tags.isEmpty {
            VStack(alignment: .leading, spacing: 8) {
                Text("Tags")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(.secondary)
                // Wraps on narrow screens without a custom layout.
                ViewThatFits(in: .horizontal) {
                    tagRow
                    tagWrap
                }
            }
        }
    }

    private var tagRow: some View {
        HStack(spacing: 6) {
            ForEach(experience.tags, id: \.self) { tag in
                TagChip(text: tag)
            }
        }
    }

    private var tagWrap: some View {
        VStack(alignment: .leading, spacing: 6) {
            ForEach(experience.tags, id: \.self) { tag in
                TagChip(text: tag)
            }
        }
    }

    private func factRow(label: String, value: String, systemImage: String) -> some View {
        HStack(spacing: 10) {
            Image(systemName: systemImage)
                .frame(width: 22)
                .foregroundStyle(.secondary)
            Text(label)
                .foregroundStyle(.secondary)
            Spacer(minLength: 12)
            Text(value)
                .multilineTextAlignment(.trailing)
        }
        .font(.subheadline)
    }

    private func formatted(_ coordinate: Coordinate) -> String {
        let latitude = String(format: "%.4f", coordinate.latitude)
        let longitude = String(format: "%.4f", coordinate.longitude)
        return "\(latitude), \(longitude)"
    }
}

struct TagChip: View {
    let text: String

    var body: some View {
        Text(text)
            .font(.caption)
            .padding(.horizontal, 10)
            .padding(.vertical, 5)
            .background(Color(.tertiarySystemFill), in: .capsule)
    }
}

#Preview {
    NavigationStack {
        ExperienceDetailView(experience: SampleData.experiences[0])
    }
}
