import SwiftData
import SwiftUI

/// The journal. Photo-first, grouped by day, newest first.
struct TimelineView: View {
    @Environment(\.modelContext) private var context

    @Query(sort: \FoodExperience.timestamp, order: .reverse)
    private var experiences: [FoodExperience]

    @State private var isPresentingNewMeal = false
    @State private var newMealDraft = ExperienceDraft.new(at: Date())
    @State private var saveError: String?

    var body: some View {
        NavigationStack {
            journalContent
                .navigationTitle("Journal")
                .navigationDestination(for: FoodExperience.self) { experience in
                    ExperienceDetailView(experience: experience)
                }
                .toolbar {
                    #if DEBUG
                    ToolbarItem(placement: .topBarTrailing) {
                        DebugMenu()
                    }
                    #endif
                }
                .overlay(alignment: .bottomTrailing) {
                    LogFoodButton {
                        newMealDraft = ExperienceDraft.new(at: Date())
                        isPresentingNewMeal = true
                    }
                    .padding(.trailing, 20)
                    .padding(.bottom, 24)
                }
                .sheet(isPresented: $isPresentingNewMeal) {
                    // The camera flow replaces this sheet at M4; the form stays, as the
                    // confirm screen behind the shutter.
                    MealFormView(
                        mode: .create,
                        draft: $newMealDraft,
                        onSave: saveNewMeal,
                        onCancel: { isPresentingNewMeal = false }
                    )
                }
                .alert("Could not save", isPresented: showingError) {
                    Button("OK") { saveError = nil }
                } message: {
                    Text(saveError ?? "")
                }
        }
    }

    @ViewBuilder
    private var journalContent: some View {
        if experiences.isEmpty {
            EmptyJournalView()
        } else {
            ScrollView {
                LazyVStack(alignment: .leading, spacing: 28) {
                    ForEach(days, id: \.day) { section in
                        daySection(day: section.day, experiences: section.experiences)
                    }
                }
                .padding(.horizontal, 16)
                .padding(.top, 8)
                // Clears the floating Log Food button.
                .padding(.bottom, 96)
            }
        }
    }

    private func daySection(day: Date, experiences: [FoodExperience]) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(DateFormatting.journalSectionTitle(for: day))
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(.secondary)

            ForEach(experiences) { experience in
                NavigationLink(value: experience) {
                    TimelineCard(experience: experience.snapshot)
                }
                .buttonStyle(.plain)
                .contextMenu {
                    Button("Delete", systemImage: "trash", role: .destructive) {
                        delete(experience)
                    }
                }
            }
        }
    }

    private var days: [(day: Date, experiences: [FoodExperience])] {
        let calendar = Calendar.current
        let grouped = Dictionary(grouping: experiences) { experience in
            calendar.startOfDay(for: experience.timestamp)
        }

        var sections: [(day: Date, experiences: [FoodExperience])] = []
        for day in grouped.keys.sorted(by: >) {
            let mealsThatDay = grouped[day, default: []].sorted { first, second in
                return first.timestamp > second.timestamp
            }
            sections.append((day: day, experiences: mealsThatDay))
        }
        return sections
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

    private func saveNewMeal() {
        do {
            _ = try ExperienceRepository(context: context).create(from: newMealDraft)
            isPresentingNewMeal = false
        } catch {
            saveError = error.localizedDescription
        }
    }

    private func delete(_ experience: FoodExperience) {
        do {
            try ExperienceRepository(context: context).delete(experience)
        } catch {
            saveError = error.localizedDescription
        }
    }
}

#Preview {
    TimelineView()
        .modelContainer(PreviewData.container())
}
