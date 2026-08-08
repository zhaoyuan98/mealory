import SwiftData
import SwiftUI

struct ExperienceDetailView: View {
    let experience: FoodExperience

    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss

    @State private var isEditing = false
    @State private var editingDraft = ExperienceDraft(timestamp: Date())
    @State private var isConfirmingDelete = false
    @State private var saveError: String?

    private var snapshot: ExperienceSnapshot {
        return experience.snapshot
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                MealPhoto(reference: snapshot.photoReference, height: 320)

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
        .navigationTitle(snapshot.displayName)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button("Edit") {
                    editingDraft = experience.draft
                    isEditing = true
                }
            }
        }
        .sheet(isPresented: $isEditing) {
            editSheet
        }
        .confirmationDialog(
            "Delete this meal?",
            isPresented: $isConfirmingDelete,
            titleVisibility: .visible
        ) {
            Button("Delete", role: .destructive, action: deleteExperience)
        } message: {
            Text("This cannot be undone.")
        }
        .alert("Could not save", isPresented: showingError) {
            Button("OK") { saveError = nil }
        } message: {
            Text(saveError ?? "")
        }
    }

    private var editSheet: some View {
        MealFormView(
            mode: .edit,
            draft: $editingDraft,
            onSave: saveEdits,
            onCancel: { isEditing = false }
        )
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(snapshot.displayName)
                .font(.title2.weight(.semibold))
            StarRatingView(rating: snapshot.rating, size: 16)
        }
    }

    private var facts: some View {
        VStack(alignment: .leading, spacing: 12) {
            if let restaurantName = snapshot.restaurantName, !restaurantName.isEmpty {
                factRow(label: "Restaurant", value: restaurantName, systemImage: "storefront")
            }
            factRow(
                label: "When",
                value: DateFormatting.fullTimestamp(snapshot.timestamp),
                systemImage: "clock"
            )
            if let mealType = snapshot.mealType {
                factRow(
                    label: "Meal",
                    value: mealType.displayName,
                    systemImage: mealType.systemImageName
                )
            }
            if let cuisine = snapshot.cuisine {
                factRow(label: "Cuisine", value: cuisine, systemImage: "globe")
            }
            if let category = snapshot.category {
                factRow(label: "Category", value: category, systemImage: "square.grid.2x2")
            }
            if let price = PriceFormatting.displayString(
                minorUnits: experience.priceMinorUnits,
                currencyCode: experience.currencyCode
            ) {
                factRow(label: "Price", value: price, systemImage: "creditcard")
            }
            if let coordinate = snapshot.coordinate {
                factRow(
                    label: "Location",
                    value: formatted(coordinate),
                    systemImage: "mappin.and.ellipse"
                )
            }

            Button("Delete Meal", systemImage: "trash", role: .destructive) {
                isConfirmingDelete = true
            }
            .padding(.top, 8)
        }
    }

    @ViewBuilder
    private var feedbackSection: some View {
        if let feedback = snapshot.feedback, !feedback.isEmpty {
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
        if !snapshot.tags.isEmpty {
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
            ForEach(snapshot.tags, id: \.self) { tag in
                TagChip(text: tag)
            }
        }
    }

    private var tagWrap: some View {
        VStack(alignment: .leading, spacing: 6) {
            ForEach(snapshot.tags, id: \.self) { tag in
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

    private var showingError: Binding<Bool> {
        return Binding(
            get: { return saveError != nil },
            set: { isShowing in
                if !isShowing {
                    saveError = nil
                }
            }
        )
    }

    private func saveEdits() {
        do {
            try ExperienceRepository(context: context).update(experience, from: editingDraft)
            isEditing = false
        } catch {
            saveError = error.localizedDescription
        }
    }

    private func deleteExperience() {
        do {
            try ExperienceRepository(context: context).delete(experience)
            dismiss()
        } catch {
            saveError = error.localizedDescription
        }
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
    let container = PreviewData.container()
    let experiences = try? ExperienceRepository(context: container.mainContext).allExperiences()
    return NavigationStack {
        if let first = experiences?.first {
            ExperienceDetailView(experience: first)
        }
    }
    .modelContainer(container)
}
