import Foundation
import SwiftData
import Testing

@testable import GafferData

struct StoreLocationTests {
    @Test func theStoreHasItsOwnNameInTheAppContainer() {
        let configuration = GafferDatabase.cloudConfiguration(
            schema: Schema(versionedSchema: GafferSchemaV1.self), inMemory: false,
            database: .none, storeURL: nil)
        #expect(configuration.name == "Gaffer")
        #expect(configuration.url.lastPathComponent == "Gaffer.store")
        #expect(configuration.url.lastPathComponent != "default.store")
        #expect(
            configuration.url.deletingLastPathComponent().standardizedFileURL
                == URL.applicationSupportDirectory.standardizedFileURL)
    }

    @Test func aGivenURLKeepsTheName() {
        let url = FileManager.default.temporaryDirectory.appending(path: "Custom.store")
        let configuration = GafferDatabase.cloudConfiguration(
            schema: Schema(versionedSchema: GafferSchemaV1.self), inMemory: false,
            database: .none, storeURL: url)
        #expect(configuration.name == "Gaffer")
        #expect(configuration.url == url)
    }

    @Test func theEmptySchemaStillOpens() throws {
        let database = try GafferDatabase.open(inMemory: true)
        #expect(GafferSchemaV1.models.isEmpty)
        #expect(database.modelContainer.configurations.first?.name == "Gaffer")
    }

    @Test func theEmptySchemaNeverAsksForCloudKit() throws {
        let database = try GafferDatabase.open(inMemory: false, cloudSync: true)
        let configuration = try #require(database.modelContainer.configurations.first)
        #expect(configuration.isStoredInMemoryOnly)
        #expect(configuration.cloudKitContainerIdentifier == nil)
    }
}
