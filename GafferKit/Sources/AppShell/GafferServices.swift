import Foundation
import GafferData
import Observation

@MainActor @Observable
public final class GafferServices {
    public static let shared = GafferServices()
    public var pendingURL: URL?
    @ObservationIgnored private var opening: Task<GafferDatabase, any Error>?

    private init() {}

    public func database(cloudSync: Bool) async throws -> GafferDatabase {
        if let opening {
            do { return try await opening.value } catch { self.opening = nil }
        }
        let task = Task.detached(priority: .userInitiated) {
            try GafferDatabase.open(cloudSync: cloudSync)
        }
        opening = task
        do {
            return try await task.value
        } catch {
            opening = nil
            throw error
        }
    }

    public static var launchCloudSync: Bool {
        #if targetEnvironment(simulator)
            false
        #else
            true
        #endif
    }
}
