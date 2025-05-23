//
//  ClipboardItem.swift
//  pastecuts
//
//  Created by huan li on 2025/1/30.
//

import AppKit
import Foundation

struct ClipboardItem: Identifiable, Codable, Equatable {
  var id: UUID
  var contents: [ClipboardContent]
  var createdAt: Date
  var sourceAppBundleIdentifier: String?
  var tagIds: [UUID]
  
  // 初始化方法
  init(id: UUID = UUID(), contents: [ClipboardContent], createdAt: Date = Date(), sourceAppBundleIdentifier: String? = nil, tagIds: [UUID] = []) {
    self.id = id
    self.contents = contents
    self.createdAt = createdAt
    self.sourceAppBundleIdentifier = sourceAppBundleIdentifier
    self.tagIds = tagIds
  }
  
  // 内容类型枚举
  enum ContentType {
    case text, image, file, multiple, empty
  }
  
  // 内容类型计算属性
  var contentType: ContentType {
    if contents.count > 1 {
      return .multiple
    } else if contents.isEmpty {
      return .empty
    } else {
      switch contents[0] {
      case .text: return .text
      case .image: return .image
      case .file: return .file
      }
    }
  }
  
  // 非编码属性
  private var _cachedIcon: NSImage?
  
  // 静态缓存
  private static var iconCache = [String: NSImage]()
  
  var sourceAppIcon: NSImage? {
    guard let bundleId = sourceAppBundleIdentifier, !bundleId.isEmpty else { return nil }
    
    // 检查缓存
    if let cachedIcon = ClipboardItem.iconCache[bundleId] {
      return cachedIcon
    }
    
    // 获取图标并缓存
    let icon = NSWorkspace.shared.icon(forFile: NSWorkspace.shared.urlForApplication(withBundleIdentifier: bundleId)?.path ?? "")
    ClipboardItem.iconCache[bundleId] = icon
    return icon
  }
  
  // 格式化时间
  var formattedTime: String {
    let formatter = DateFormatter()
    formatter.dateStyle = .short
    formatter.timeStyle = .short
    return formatter.string(from: createdAt)
  }
  
  // 描述计算属性
  var description: String {
    if contents.count > 1 {
      return "\(contents.count) 个文件"
    } else if contents.isEmpty {
      return "空"
    } else {
      switch contents[0] {
      case .text:
        return "文本"
      case .image:
        return "图片"
      case .file:
        return "文件"
      }
    }
  }
  
  // 预览内容计算属性
  var previewContent: String {
    if contents.isEmpty { return "" }
    
    switch contents[0] {
    case .text(let text):
      let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
      let preview = String(trimmed.prefix(100))
      return preview.replacingOccurrences(of: "\n", with: " ")
    case .image:
      return "图片"
    case .file(let url):
      return url.lastPathComponent
    }
  }
  
  // 标签操作方法
  mutating func addTag(_ tagId: UUID) {
    if !tagIds.contains(tagId) {
      tagIds.append(tagId)
    }
  }
  
  mutating func removeTag(_ tagId: UUID) {
    tagIds.removeAll { $0 == tagId }
  }
  
  func hasTag(_ tagId: UUID) -> Bool {
    return tagIds.contains(tagId)
  }
  
  static func == (lhs: ClipboardItem, rhs: ClipboardItem) -> Bool {
    return lhs.id == rhs.id
  }
  
  enum CodingKeys: String, CodingKey {
    case id, contents, createdAt, sourceAppBundleIdentifier, tagIds
  }
}