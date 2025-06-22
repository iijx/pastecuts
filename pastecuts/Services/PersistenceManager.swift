import Foundation
import SwiftData

@Observable
@MainActor
class PersistenceManager: ObservableObject {
    static let shared = PersistenceManager()

    var container: ModelContainer

    private init() {
        // The initial container is created based on the saved user setting.
        let syncEnabled = UserDefaults.standard.bool(forKey: "iCloudSync")
        self.container = Self.createContainer(iCloudSync: syncEnabled)
    }

    /// Switches the storage type between local and iCloud.
    /// This involves creating a new container and migrating data.
    func switchStorage(iCloudSync: Bool) {
        let newContainer = Self.createContainer(iCloudSync: iCloudSync)
        
        // This is the place for data migration logic.
        // For now, we will just switch, but this means data will not be preserved.
        // We will address migration in the next step.
        print("Switching container. Data migration logic needs to be added here.")

        // Switch to the new container
        self.container = newContainer
    }

    /// Creates a ModelContainer based on the sync preference.
    private static func createContainer(iCloudSync: Bool) -> ModelContainer {
        let schema = Schema([ClipItem.self, ClipContent.self, ClipTag.self])

        // If iCloud sync is enabled, try to create the cloud container first.
        if iCloudSync {
            let cloudConfig = ModelConfiguration(
                cloudKitDatabase: .automatic
            )
            
            do {
                print("Attempting to create iCloud container.")
                return try ModelContainer(for: schema, configurations: [cloudConfig])
            } catch {
                print("Failed to create iCloud container, falling back to local. Error: \(error)")
                // If it fails, fall through to create a local container.
            }
        }

        // Create a local container if sync is off or if iCloud setup failed.
        do {
            print("Creating local container.")
            return try ModelContainer(for: schema)
        } catch {
            fatalError("Failed to create even the local container. This is a critical error. Error: \(error)")
        }
    }
} 