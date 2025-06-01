import Foundation
import SwiftData
import SwiftUI

// 分类枚举 - 移动到这里以便全局访问
enum FilterClipType: Equatable, Hashable, Identifiable {
  case all
  case displayType(ClipDisplayType)

  var id: String {
    switch self {
    case .all: return "all"
    case .displayType(let displayType): return displayType.id
    }
  }

  var name: String {
    switch self {
    case .all: return "全部"
    case .displayType(let displayType): return displayType.description
    }
  }
  
  // 添加这个计算属性来获取 ClipDisplayType
  var clipDisplayType: ClipDisplayType? {
    switch self {
    case .all: return nil
    case .displayType(let displayType): return displayType
    }
  }

  func matches(displayType: ClipDisplayType) -> Bool {
    switch self {
    case .all:
      return true
    case .displayType(let t):
      return t == displayType
    }
  }
}

@Observable
final class AppState {
  static let shared = AppState()
  static let defaultTagId = UUID(uuidString: "00000000-0000-0000-0000-000000000000")!

  var selectedClipTagId: UUID = defaultTagId
  var searchText: String = ""
  var selectedClipType: FilterClipType = .all

  var modelContext: ModelContext?

  func setModelContext(_ context: ModelContext) {
    self.modelContext = context
  }

  func setDefaultTagId() {
    self.selectedClipTagId = AppState.defaultTagId
  }

  func setSelectedClipTagId(_ id: UUID) {
    self.selectedClipTagId = id
  }

  func setSelectedClipType(_ type: FilterClipType) {
    self.selectedClipType = type
  }

  func setSearchText(_ text: String) {
    self.searchText = text
  }
}
