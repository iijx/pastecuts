//
//  ClipItem.swift
//  pastecuts
//
//  Created by huan li on 2025/5/25.
//

import AppKit
import Foundation
import SwiftData

// ClipItem content type enum for UI purposes
enum ClipItemContentType {
  case text, image, file, multiple, empty
}

@Model
final class ClipItem {
  var id: UUID
  var createdAt: Date
  var sourceAppBundleIdentifier: String?
  
  // Relationships
  @Relationship(deleteRule: .cascade)
  var contents: [ClipContent] = []
  
  @Relationship(deleteRule: .nullify)
  var clipTags: [ClipTag] = []
  
  // Initialize with empty contents
  init(id: UUID = UUID(), createdAt: Date = Date(), sourceAppBundleIdentifier: String? = nil) {
    self.id = id
    self.createdAt = createdAt
    self.sourceAppBundleIdentifier = sourceAppBundleIdentifier
  }
  
  // Initialize with contents
  convenience init(id: UUID = UUID(), contents: [ClipContent], createdAt: Date = Date(), sourceAppBundleIdentifier: String? = nil) {
    self.init(id: id, createdAt: createdAt, sourceAppBundleIdentifier: sourceAppBundleIdentifier)
    self.contents = contents
  }
  
  // Content type computed property
  var contentType: ClipItemContentType {
    if contents.count > 1 {
      return .multiple
    } else if contents.isEmpty {
      return .empty
    } else {
      return contents[0].contentType == .text ? .text :
             contents[0].contentType == .image ? .image : .file
    }
  }
  
  // Static cache for app icons
  private static var iconCache = [String: NSImage]()
  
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
    return formatter.string(from: createdAt)
  }
  
  // Description computed property
  var description: String {
    if contents.count > 1 {
      return "\(contents.count) 个文件"
    } else if contents.isEmpty {
      return "空"
    } else {
      switch contents[0].contentType {
      case .text:
        return "文本"
      case .image:
        return "图片"
      case .file:
        return "文件"
      }
    }
  }
  
  // Preview content computed property
  var previewContent: String {
    if contents.isEmpty { return "" }
    return contents[0].previewContent
  }
  
  // Helper methods for tag management
  func addTag(_ tag: ClipTag) {
    if !clipTags.contains(where: { $0.id == tag.id }) {
      clipTags.append(tag)
      // SwiftData automatically manages the inverse relationship
    }
  }
  
  func removeTag(_ tag: ClipTag) {
    clipTags.removeAll(where: { $0.id == tag.id })
    // SwiftData automatically manages the inverse relationship
  }
  
  // Helper methods for content management
  func addContent(_ content: ClipContent) {
    contents.append(content)
  }
  
  func removeContent(_ content: ClipContent) {
    contents.removeAll(where: { $0.id == content.id })
  }
}
