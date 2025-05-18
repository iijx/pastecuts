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
  
  // 非编码属性
  var sourceAppIcon: NSImage? {
    guard let bundleId = sourceAppBundleIdentifier else { return nil }
    return NSWorkspace.shared.icon(forFile: NSWorkspace.shared.urlForApplication(withBundleIdentifier: bundleId)?.path ?? "")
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
      return text.prefix(100).replacingOccurrences(of: "\n", with: " ")
    case .image:
      return "图片"
    case .file(let url):
      return url.lastPathComponent
    }
  }
  
  static func == (lhs: ClipboardItem, rhs: ClipboardItem) -> Bool {
    return lhs.id == rhs.id
  }
  
  enum CodingKeys: String, CodingKey {
    case id, contents, createdAt, sourceAppBundleIdentifier, tagIds
  }
}