
import Foundation
import SwiftUI
import SwiftData

@Model
final class ClipItem {
  // Static cache for app icons
  private static var iconCache = [String: NSImage]()

  var id: UUID = UUID()

  var sourceAppBundleIdentifier: String?

  var searchableTextSnippetLowercased: String?

  var createdAt: Date? = Date()

  var displayTypeRaw: String? = ClipDisplayType.unknown.rawValue

  var displayType: ClipDisplayType? {
    get {
      return displayTypeRaw.flatMap { ClipDisplayType(rawValue: $0) }
    }
    set {
      displayTypeRaw = newValue?.rawValue
    }
  }
  
  // Relationships
  @Relationship(deleteRule: .cascade, inverse: \ClipContent.clipItem)
  var contents: [ClipContent]? = []
  
  @Relationship(deleteRule: .nullify, inverse: \ClipTag.items)
  var clipTags: [ClipTag]? = []
  
  // Initialize with empty contents
  init(id: UUID = UUID(), sourceAppBundleIdentifier: String? = nil) {
    self.id = id
    self.sourceAppBundleIdentifier = sourceAppBundleIdentifier
    self.contents = []
    self.clipTags = []  
    self.displayType = ClipDisplayType.unknown
    self.createdAt = Date()
  }
  
  // App icon computed property
  var sourceAppIcon: NSImage? {
    guard let bundleId = sourceAppBundleIdentifier, !bundleId.isEmpty else { return nil }
    
    // Check cache
    if let cachedIcon = ClipItem.iconCache[bundleId] {
      return cachedIcon
    }
    
    // Get icon and cache it
    let icon = NSWorkspace.shared.icon(forFile: NSWorkspace.shared.urlForApplication(withBundleIdentifier: bundleId)?.path ?? "")
    ClipItem.iconCache[bundleId] = icon
    return icon
  }
  
  // Formatted time
  var formattedTime: String {
    let formatter = DateFormatter()
    formatter.dateStyle = .short
    formatter.timeStyle = .short
    return formatter.string(from: createdAt ?? Date())
  }
  
  // Description computed property
  var description: String {
    if contents?.count ?? 0 > 1 {
      return "\(String(describing: contents?.count)) 个文件"
    } else if contents?.isEmpty ?? true {
      return "空"
    } else {
      switch contents?[0].type {
        case .text:
          return "文本"
        case .image:
          return "图片"
        case .file:
          return "文件"
        default:
          return ""
      }
    }
  }
  
  // Preview content computed property
  var previewContent: String {
    if let contents = contents,
      contents.count > 0 {
      return contents[0].previewContent
    }
    return ""
  }
  
  // Helper methods for tag management
  func addTag(_ tag: ClipTag) {
    if var clipTags = clipTags,
      !clipTags.contains(where: { $0.id == tag.id }) {
      clipTags.append(tag)
      // SwiftData automatically manages the inverse relationship
    }
  }

  func removeAllTags() {
    clipTags?.removeAll()
    // SwiftData automatically manages the inverse relationship
  }
  
  func removeTag(_ tag: ClipTag) {
    if var clipTags = clipTags {
      clipTags.removeAll(where: { $0.id == tag.id })
    }
    // SwiftData automatically manages the inverse relationship
  }

  func addContent(_ content: ClipContent) {
    if self.contents == nil {
        self.contents = []
    }
    self.contents?.append(content)
    // SwiftData automatically manages the inverse relationship
  }

  func removeContent(_ content: ClipContent) {
    if var contents = contents {
      contents.removeAll(where: { $0.id == content.id })
    }
    // SwiftData automatically manages the inverse relationship
  }
}


