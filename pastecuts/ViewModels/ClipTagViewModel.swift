//
//  ClipTagViewModel.swift
//  pastecuts
//
//  Created by huan li on 2025/1/30.
//

import Foundation
import SwiftUI
import Combine
import SwiftData

class ClipTagViewModel: ObservableObject {
  static let shared = ClipTagViewModel()
  
  private let storageService: StorageService

  @Published var clipTags: [ClipTag] = []
  @Published var selectedTagId: UUID = UUID() // 先生成一个，后面init时会重新设置

  // "全部"标签的id（用于判断不可删除）
  public var tagAllId: UUID {
    clipTags.first(where: { $0.type == .appDefault })?.id ?? UUID()
  }

  private init() {
    self.storageService = StorageService()
    // 加载标签
    loadClipTags()
    
    // 初始化时，将selectedTagId设置为tags中的第一个标签的id
    if !clipTags.isEmpty {
      selectedTagId = tagAllId
    }
  }
  
  func addClipTag(name: String, color: Color = .blue) -> ClipTag {
    // 创建新标签
    let colorHex = color.toHex() ?? "#0000FF"
    let newClipTag = ClipTag(name: name, colorHex: colorHex, type: .custom)
    
    // 保存到 SwiftData
    storageService.saveClipTag(newClipTag)
    
    return newClipTag
  }
  
  func updateClipTag(_ clipTag: ClipTag, name: String? = nil, color: Color? = nil) {
    
    // 更新属性
    if let name = name {
      clipTag.name = name
    }
    if let color = color {
      clipTag.color = color // 这会自动更新 colorHex
    }
    
    // SwiftData 会自动保存变更，因为 ClipTag 是引用类型
  }
  
  func removeClipTag(_ clipTag: ClipTag) {
    // 不允许删除"全部"标签
    guard clipTag.id != tagAllId else { return }
    
    // 从 SwiftData 中删除
    storageService.deleteClipTag(clipTag)
    
    // 如果删除的是当前选中的标签，则切换到"全部"标签
    if selectedTagId == clipTag.id {
      selectedTagId = tagAllId
    }
  }
  
  // MARK: - Data Loading
  
  func loadClipTags() {
    // 从 SwiftData 加载标签
    let loadedTags = storageService.fetchClipTags()
    
    if !loadedTags.isEmpty {
      self.clipTags = loadedTags
    } else {
      // 初始化默认标签
      let defaultClipTag = ClipTag(id: UUID(), name: "全部", colorHex: "#0000FF", type: .appDefault)
      storageService.saveClipTag(defaultClipTag)
      self.clipTags = [defaultClipTag]
    }
  }
  
  // 获取标签的方法
  func getClipTag(byId id: UUID) -> ClipTag? {
    return clipTags.first { $0.id == id }
  }
  
  // 获取标签的项目数量
  func getItemCount(forTagId id: UUID) -> Int {
    if id == tagAllId {
      return ClipViewModel.shared.items.count
    } else {
      return clipTags.first(where: { $0.id == id })?.items.count ?? 0
    }
  }
}
