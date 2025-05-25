//
//  TagViewModel.swift
//  pastecuts
//
//  Created by huan li on 2025/1/30.
//

import Foundation
import SwiftUI
import Combine

class TagViewModel: ObservableObject {
  static let shared = TagViewModel()
  
  private let storageService: StorageService

  @Published var tags: [Tag] = []
  @Published var selectedTagId: UUID = UUID(); // 先生成一个，后面init时会重新设置

  // "全部"标签的id（用于判断不可删除）
  public var tagAllId: UUID {
    tags.first(where: { $0.type == .appDefault })?.id ?? UUID()
  }

  private init() {
    self.storageService = StorageService()
    // 加载标签
    loadTags()
    
    // 初始化时，将selectedTagId设置为tags中的第一个标签的id
    selectedTagId = tagAllId
  }
  
  func addTag(name: String, color: Color = .blue) -> Tag {
    let newTag = Tag(name: name, color: color, type: .custom)
    tags.append(newTag)
    saveTags()
    return newTag
  }
  
  func updateTag(id: UUID, name: String? = nil, color: Color? = nil) {
    guard let index = tags.firstIndex(where: { $0.id == id }) else { return }
    
    var tag = tags[index]
    if let name = name {
      tag.name = name
    }
    if let color = color {
      tag.color = color
    }
    
    tags[index] = tag
    saveTags()
  }
  
  func removeTag(id: UUID) {
    // 不允许删除"全部"标签
    guard id != tagAllId else { return }
    
    tags.removeAll { $0.id == id }
    
    // 如果删除的是当前选中的标签，则切换到"全部"标签
    if selectedTagId == id {
      selectedTagId = tagAllId
    }
    
    saveTags()
    
    // 更新剪贴板项目中的标签引用
    let clipViewModel = ClipViewModel.shared
    for (index, item) in clipViewModel.items.enumerated() {
      if item.tagId == id {
        var updatedItem = item
        updatedItem.tagId = nil
        clipViewModel.items[index] = updatedItem
      }
    }
  }
  
  // MARK: - Private Methods
  func loadTags() {
    if let loadedTags = storageService.loadTags() {
      self.tags = loadedTags
    } else {
      // 初始化默认标签
      self.tags = [
        Tag(id: UUID(), name: "全部", color: .blue, type: .appDefault)
      ]
      saveTags()
    }
  }
  
  private func saveTags() {
    storageService.saveTags(tags)
  }
}
