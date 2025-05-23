import AppKit
import SwiftUI

struct TopMenuView: View {
  @State private var isCollapsed: Bool = true
  @State private var selectedTab: ClipboardType = .text
  @Binding var searchText: String
  @StateObject private var appState = AppState.shared

  private func handleTagEdit(_ tag: Tag, _ newName: String) {
    if let index = appState.tags.firstIndex(where: { $0.id == tag.id }) {
      // 确保新名称不为空再更新，或者根据业务逻辑处理空名称
      if !newName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
        appState.tags[index].name = newName
      }
    }
    appState.editingTagId = nil
    appState.currentEditingTagName = "" // 清空编辑中的文本
  }

  private func handleTagDelete(_ tag: Tag) {
    if tag.name != "全部" {
      appState.tags.removeAll(where: { $0.id == tag.id })
    }
  }

  private func handleColorChange(_ tag: Tag, _ color: Color) {
    if let index = appState.tags.firstIndex(where: { $0.id == tag.id }) {
      appState.tags[index].color = color
    }
  }
  private var pasteTypeView: some View {
    PasteTypeView()
  }

  private func handleTagCancelEdit() {
    appState.editingTagId = nil
    appState.currentEditingTagName = "" // 清空编辑中的文本
  }

  private func handleTagStartEdit(_ tag: Tag) {
    appState.currentEditingTagName = tag.name // 初始化编辑文本
    appState.editingTagId = tag.id
  }

  var body: some View {
    HStack(spacing: 16) {
      pasteTypeView
      SearchBar(
        searchText: $searchText,
        onSearchChanged: { _ in
          // 处理搜索文本变化
        }
      )
      TagBarView()
    }
    .padding(.horizontal, 16)
    .frame(maxWidth: .infinity)
    .frame(height: 40)
    .onAppear {
      if let firstTag = appState.tags.first {
        appState.selectedTagId = firstTag.id
      }
    }
  }
}

extension NSTextField {
  override open var focusRingType: NSFocusRingType {
    get {
      return .none
    }
    set {}
  }
}
