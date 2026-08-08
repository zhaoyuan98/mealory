import Foundation
import SwiftData

/// Versioned from the first release so later phases add fields as migration stages
/// rather than as a refactor. See docs/plan-phase-1-3.md §4.7.
enum SchemaV1: VersionedSchema {
    static var versionIdentifier: Schema.Version {
        return Schema.Version(1, 0, 0)
    }

    static var models: [any PersistentModel.Type] {
        return [FoodExperience.self, Restaurant.self]
    }
}

enum MealoryMigrationPlan: SchemaMigrationPlan {
    static var schemas: [any VersionedSchema.Type] {
        return [SchemaV1.self]
    }

    static var stages: [MigrationStage] {
        return []
    }
}
