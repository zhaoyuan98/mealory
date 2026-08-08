import Foundation
import SwiftData

enum PhotoMaintenance {
    /// Run at launch. Deleting a record and deleting its file cannot be made atomic across
    /// two stores, so rather than pretending otherwise the app reconciles them on the way
    /// in — which also mops up anything a crash left behind mid-delete.
    @MainActor
    static func sweepOrphans(context: ModelContext, store: any PhotoStore) async {
        do {
            let descriptor = FetchDescriptor<FoodExperience>()
            let experiences = try context.fetch(descriptor)
            let known = Set(experiences.compactMap { $0.photoFileName })
            let removed = try await store.removeOrphans(keeping: known)
            if removed > 0 {
                print("Removed \(removed) orphaned photo(s).")
            }
        } catch {
            // Housekeeping. A failure here costs disk space, never data, so it must not
            // surface as an error the user has to dismiss.
            print("Photo sweep failed: \(error)")
        }
    }
}
