import Foundation
import SwiftData

@Observable
@MainActor
class PersistenceManager {
    static let shared = PersistenceManager()

    var container: ModelContainer

    private init() {
        // The initial container is created based on the saved user setting.
        let syncEnabled = UserDefaults.standard.bool(forKey: "iCloudSync")
        self.container = Self.createContainer(iCloudSync: syncEnabled)
    }

    /// Switches the storage type between local and iCloud.
    /// This involves creating a new container and migrating data.
    @discardableResult
    func switchStorage(iCloudSync: Bool) -> ModelContainer {
        let oldContainer = self.container
        let newContainer = Self.createContainer(iCloudSync: iCloudSync)

        migrateDataIfNeeded(from: oldContainer, to: newContainer)

        // Switch to the new container
        self.container = newContainer
        return newContainer
    }

    private func migrateDataIfNeeded(from oldContainer: ModelContainer, to newContainer: ModelContainer) {
        let oldContext = ModelContext(oldContainer)
        let newContext = ModelContext(newContainer)

        do {
            let existingItemCount = try newContext.fetchCount(FetchDescriptor<ClipItem>())
            let existingTagCount = try newContext.fetchCount(FetchDescriptor<ClipTag>())
            guard existingItemCount == 0 && existingTagCount == 0 else {
                print("Skipping storage migration because destination already contains data.")
                return
            }

            let oldTags = try oldContext.fetch(FetchDescriptor<ClipTag>())
            let oldItems = try oldContext.fetch(FetchDescriptor<ClipItem>())
            var tagById: [UUID: ClipTag] = [:]

            for oldTag in oldTags {
                let tagCopy = ClipTag(id: oldTag.id, name: oldTag.name, colorHex: oldTag.colorHex)
                tagCopy.createdAt = oldTag.createdAt
                newContext.insert(tagCopy)
                tagById[oldTag.id] = tagCopy
            }

            for oldItem in oldItems {
                let itemCopy = ClipItem(id: oldItem.id, sourceAppBundleIdentifier: oldItem.sourceAppBundleIdentifier)
                itemCopy.searchableTextSnippetLowercased = oldItem.searchableTextSnippetLowercased
                itemCopy.createdAt = oldItem.createdAt
                itemCopy.displayTypeRaw = oldItem.displayTypeRaw
                itemCopy.contents = oldItem.contents?.map { oldContent in
                    ClipContent(
                        id: oldContent.id,
                        type: oldContent.type,
                        text: oldContent.text,
                        filePath: oldContent.filePath,
                        sandboxFilePath: oldContent.sandboxFilePath,
                        isLikelyCode: oldContent.isLikelyCode,
                        richTextFormat: oldContent.richTextFormat
                    )
                } ?? []
                itemCopy.clipTags = oldItem.clipTags?.compactMap { tagById[$0.id] } ?? []
                newContext.insert(itemCopy)
            }

            try newContext.save()
            print("Migrated \(oldItems.count) clipboard items and \(oldTags.count) tags to the new storage.")
        } catch {
            print("Storage migration failed: \(error)")
        }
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
