import SwiftUI

/// The journal. Photo-first, grouped by day, newest first.
struct TimelineView: View {
    /// M0 renders static sample data. At M1 this becomes `@Query`, and the rest of
    /// this view is unaffected because it already works on snapshots.
    private let experiences: [ExperienceSnapshot] = SampleData.experiences

    @State private var isPresentingCapture = false

    var body: some View {
        NavigationStack {
            journalContent
                .navigationTitle("Journal")
                .navigationDestination(for: ExperienceSnapshot.self) { experience in
                    ExperienceDetailView(experience: experience)
                }
                .overlay(alignment: .bottomTrailing) {
                    LogFoodButton {
                        isPresentingCapture = true
                    }
                    .padding(.trailing, 20)
                    .padding(.bottom, 24)
                }
                .sheet(isPresented: $isPresentingCapture) {
                    CaptureStubView()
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

    private func daySection(day: Date, experiences: [ExperienceSnapshot]) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(DateFormatting.journalSectionTitle(for: day))
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(.secondary)

            ForEach(experiences) { experience in
                NavigationLink(value: experience) {
                    TimelineCard(experience: experience)
                }
                .buttonStyle(.plain)
            }
        }
    }

    private var days: [(day: Date, experiences: [ExperienceSnapshot])] {
        let calendar = Calendar.current
        let grouped = Dictionary(grouping: experiences) { experience in
            calendar.startOfDay(for: experience.timestamp)
        }

        var sections: [(day: Date, experiences: [ExperienceSnapshot])] = []
        for day in grouped.keys.sorted(by: >) {
            let mealsThatDay = grouped[day, default: []].sorted { first, second in
                return first.timestamp > second.timestamp
            }
            sections.append((day: day, experiences: mealsThatDay))
        }
        return sections
    }
}

#Preview {
    TimelineView()
}
