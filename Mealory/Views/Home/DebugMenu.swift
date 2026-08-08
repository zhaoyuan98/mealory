#if DEBUG
import SwiftData
import SwiftUI

/// Debug-only. Typing six meals by hand to look at the journal is not a good use of
/// anyone's time, and the seeded data doubles as a check that dedupe works.
struct DebugMenu: View {
    @Environment(\.modelContext) private var context

    var body: some View {
        Menu {
            Button("Seed sample meals", systemImage: "text.badge.plus") {
                seed()
            }
            Button("Delete all meals", systemImage: "trash", role: .destructive) {
                deleteAll()
            }
        } label: {
            Image(systemName: "ladybug")
        }
    }

    private func seed() {
        let repository = ExperienceRepository(context: context)
        do {
            for draft in SampleData.drafts() {
                _ = try repository.create(from: draft)
            }
        } catch {
            // Debug-only affordance; a failure here should not be dressed up as a
            // user-facing error.
            print("Seeding failed: \(error)")
        }
    }

    private func deleteAll() {
        do {
            try context.delete(model: FoodExperience.self)
            try context.delete(model: Restaurant.self)
            try context.save()
        } catch {
            print("Clearing the store failed: \(error)")
        }
    }
}
#endif
