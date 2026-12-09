import Foundation
import GafferDomain
import SwiftData

public struct GafferDatabase: RepositoryProvider {
    public static let cloudContainer = "iCloud.gaffer"
    public let modelContainer: ModelContainer
    let store: GafferStore

    public init(modelContainer: ModelContainer) {
        self.modelContainer = modelContainer
        store = GafferStore(modelContainer: modelContainer)
    }

    public static func open(inMemory: Bool = false, cloudSync: Bool = true, storeURL: URL? = nil)
        throws -> GafferDatabase
    {
        let schema = Schema(versionedSchema: GafferSchemaV1.self)
        let isEmpty = GafferSchemaV1.models.isEmpty
        let database: ModelConfiguration.CloudKitDatabase =
            inMemory || !cloudSync || isEmpty ? .none : .private(cloudContainer)
        let configuration = cloudConfiguration(
            schema: schema, inMemory: inMemory || isEmpty, database: database,
            storeURL: isEmpty ? nil : storeURL)
        return GafferDatabase(
            modelContainer: try ModelContainer(
                for: schema, migrationPlan: GafferMigrationPlan.self,
                configurations: configuration))
    }

    static let cloudConfigurationName = "Gaffer"

    static func cloudConfiguration(
        schema: Schema, inMemory: Bool, database: ModelConfiguration.CloudKitDatabase,
        storeURL: URL?
    ) -> ModelConfiguration {
        if let storeURL {
            return ModelConfiguration(
                cloudConfigurationName, schema: schema, url: storeURL, cloudKitDatabase: database)
        }
        return ModelConfiguration(
            cloudConfigurationName, schema: schema, isStoredInMemoryOnly: inMemory,
            groupContainer: .none, cloudKitDatabase: database)
    }

    public var storeURL: URL? { modelContainer.configurations.first?.url }

    public var repositories: Repositories {
        Repositories()
    }
}
