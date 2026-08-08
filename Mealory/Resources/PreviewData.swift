import Foundation
import SwiftData

/// In-memory containers for SwiftUI Previews. Nothing here touches disk.
@MainActor
enum PreviewData {
    static func container(seeded: Bool = true) -> ModelContainer {
        do {
            let container = try ModelContainerFactory.makeInMemoryContainer()
            if seeded {
                let repository = ExperienceRepository(context: container.mainContext)
                for draft in SampleData.drafts() {
                    _ = try repository.create(from: draft)
                }
            }
            return container
        } catch {
            fatalError("Could not build the preview container: \(error)")
        }
    }
}
