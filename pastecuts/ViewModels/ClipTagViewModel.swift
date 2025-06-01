//
//  ClipTagViewModel.swift
//  pastecuts
//
//  Created by huan li on 2025/1/30.
//
import Foundation
import SwiftUI
import SwiftData

final class ClipTagViewModel {
  static let shared = ClipTagViewModel()
  var modelContext: ModelContext?
  // 设置 ModelContext 的方法，应该在视图初始化时调用
  func setModelContext(_ context: ModelContext) {
    self.modelContext = context
  }
  
  func addClipTag(name: String, color: Color = .blue) -> ClipTag {
    // 创建新标签
    let colorHex = color.toHex() ?? "#0000FF"
    let newClipTag = ClipTag(name: name, colorHex: colorHex, type: .custom)
    
    // 保存到 SwiftData
    modelContext?.insert(newClipTag)
    try? modelContext?.save()
    
    return newClipTag
  }
  
  // 更新属性
  func updateClipTag(_ clipTag: ClipTag, name: String? = nil, color: Color? = nil) {
    if let name = name {
      clipTag.name = name
    }
    if let color = color {
      clipTag.color = color // 这会自动更新 colorHex
    }
    try? modelContext?.save()
  }
  
  func removeClipTag(_ clipTag: ClipTag) {
    // 从 SwiftData 中删除
    modelContext?.delete(clipTag)
    try? modelContext?.save()
  }
}
