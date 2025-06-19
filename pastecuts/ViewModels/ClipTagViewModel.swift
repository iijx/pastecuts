//
//  ClipTagViewModel.swift
//  pastecuts
//
//  Created by huan li on 2025/1/30.
//
import Foundation
import SwiftUI
import SwiftData

@Observable
@MainActor
final class ClipTagViewModel {
  static let shared = ClipTagViewModel()
  private var modelContext: ModelContext?
  
  // 添加标签数据属性
  private(set) var allTags: [ClipTag] = []
  
  // 设置 ModelContext 的方法，应该在视图初始化时调用
  func setModelContext(_ context: ModelContext) {
    self.modelContext = context
    loadAllTags() // 初始化时加载标签
  }
  
  // 加载所有标签
  private func loadAllTags() {
    guard let modelContext = modelContext else { return }
    
    do {
      let descriptor = FetchDescriptor<ClipTag>(sortBy: [SortDescriptor(\.createdAt)])
      allTags = try modelContext.fetch(descriptor)
    } catch {
      print("Error loading tags: \(error)")
    }
  }
  
  // 重写现有方法，添加数据刷新
  func addClipTag(name: String, colorHex: String? = nil) -> ClipTag {
    // 创建新标签
    let colorHex = colorHex ?? "#0000FF"
    let newClipTag = ClipTag(name: name, colorHex: colorHex)
    
    // 保存到 SwiftData
    modelContext?.insert(newClipTag)
    try? modelContext?.save()
    loadAllTags() // 添加后刷新
    return newClipTag
  }
  
  func updateClipTag(_ clipTag: ClipTag, name: String? = nil, colorHex: String? = nil) {
    if let name = name {
      clipTag.name = name
    }
    if let colorHex = colorHex {
      clipTag.colorHex = colorHex // 这会自动更新 colorHex
    }
    try? modelContext?.save()
    loadAllTags() // 更新后刷新
  }
  
  func removeClipTag(_ clipTag: ClipTag) {
    // 从 SwiftData 中删除
    modelContext?.delete(clipTag)
    try? modelContext?.save()
    loadAllTags() // 删除后刷新
  }
}
