import Foundation
import SwiftData

enum ModelContainerFactory {
    /// CloudKit is deliberately not configured yet — Phase 8, once local persistence
    /// has proven stable. The schema already obeys its rules.
    static func makeAppContainer() -> ModelContainer {
        let schema = Schema(versionedSchema: SchemaV1.self)
        let configuration = ModelConfiguration(schema: schema, isStoredInMemoryOnly: false)
        do {
            return try ModelContainer(
                for: schema,
                migrationPlan: MealoryMigrationPlan.self,
                configurations: configuration
            )
        } catch {
            // A store that cannot open is unrecoverable at launch, and failing loudly
            // beats running against a silently empty database.
            fatalError("Could not open the Mealory store: \(error)")
        }
    }

    /// Used by tests and Previews. Nothing touches disk, so cases cannot leak state.
    static func makeInMemoryContainer() throws -> ModelContainer {
        let schema = Schema(versionedSchema: SchemaV1.self)
        let configuration = ModelConfiguration(schema: schema, isStoredInMemoryOnly: true)
        return try ModelContainer(for: schema, configurations: configuration)
    }
}
