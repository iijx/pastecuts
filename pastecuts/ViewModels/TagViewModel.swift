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
  @Published var selectedTagId: UUID
  
  let allItemsTag = Tag(id: UUID(), name: "全部", color: .blue)
  
  private init() {
    self.storageService = StorageService()
    self.selectedTagId = allItemsTag.id
    
    // 加载标签
    loadTags()
    
    // 确保"全部"标签始终存在
    if !tags.contains(where: { $0.id == allItemsTag.id }) {
      tags.insert(allItemsTag, at: 0)
    }
  }
  
  func addTag(name: String, color: Color = .blue) -> Tag {
    // 检查是否已存在同名标签
    if let existingTag = tags.first(where: { $0.name == name }) {
      return existingTag
    }
    
    let newTag = Tag(name: name, color: color)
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
    guard id != allItemsTag.id else { return }
    
    tags.removeAll { $0.id == id }
    
    // 如果删除的是当前选中的标签，则切换到"全部"标签
    if selectedTagId == id {
      selectedTagId = allItemsTag.id
    }
    
    saveTags()
    
    // 更新剪贴板项目中的标签引用
    let clipboardViewModel = ClipboardViewModel.shared
    for (index, item) in clipboardViewModel.items.enumerated() {
      if item.tagIds.contains(id) {
        var updatedItem = item
        updatedItem.tagIds.removeAll { $0 == id }
        clipboardViewModel.items[index] = updatedItem
      }
    }
  }
  
  // MARK: - Private Methods
  
  private func loadTags() {
    if let loadedTags = storageService.loadTags() {
      self.tags = loadedTags
    } else {
      // 初始化默认标签
      self.tags = [
        allItemsTag,
        Tag(name: "收藏", color: .yellow),
        Tag(name: "代码", color: .green)
      ]
      saveTags()
    }
  }
  
  private func saveTags() {
    storageService.saveTags(tags)
  }
}