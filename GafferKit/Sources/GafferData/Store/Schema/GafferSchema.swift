import Foundation
import SwiftData

public enum GafferSchemaV1: VersionedSchema {
    public static var versionIdentifier: Schema.Version { .init(1, 0, 0) }
    public static var models: [any PersistentModel.Type] {
        [ItemEntity.self]
    }
}

public enum GafferMigrationPlan: SchemaMigrationPlan {
    public static var schemas: [any VersionedSchema.Type] {
        [GafferSchemaV1.self]
    }
    public static var stages: [MigrationStage] {
        []
    }
}
