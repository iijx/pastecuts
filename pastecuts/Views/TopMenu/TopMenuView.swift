import AppKit
import SwiftUI

struct TopMenuView: View {
  @State private var isCollapsed: Bool = true
  @State private var selectedTab: ClipboardType = .text
  @Binding var searchText: String
  @StateObject private var appState = AppState.shared
  @Environment(\.colorScheme) private var colorScheme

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
    ZStack {
        // Layer 1: Primary background color
        Color("PanelBg")
            .edgesIgnoringSafeArea(.all)
            
        // Layer 2: Subtle frosted glass effect on top of the primary color
        VisualEffectView(material: .hudWindow, blendingMode: .behindWindow)
            .opacity(0.1) // Reduced opacity for a subtle frosted glass effect
            .edgesIgnoringSafeArea(.all)
        
        // white stroke circle
        Circle()
          .stroke(Color("PanelBg"), lineWidth: 1)
          .frame(width: 16, height: 16)
          .offset(x: 16, y: 16)

        // Layer 3: Actual content
        HStack(spacing: 12) { // Reduced spacing for more items
          pasteTypeView
            .layoutPriority(0) // Lower priority, takes needed space

          SearchBar(
            searchText: $searchText
          )
          .layoutPriority(1) // Higher priority, can expand

          TagBarView()
            .layoutPriority(0) // Lower priority
          
          // Add a subtle divider if needed, or rely on spacing
          // Divider().frame(height: 20).padding(.horizontal, 4)

          AgentActionView()
            .layoutPriority(0) // Lower priority
        }
        // .padding(.horizontal, 10) // Optional: If content needs padding within the bar itself
    }
    .frame(maxWidth: .infinity)
    .frame(height: 48)
    .clipShape(RoundedRectangle(cornerRadius: 16))
    .overlay(
      RoundedRectangle(cornerRadius: 16)
        .stroke(colorScheme == .dark ? Color.white.opacity(0.15): Color.black.opacity(0.1), lineWidth: 0.5)
    )
    // .shadow(
    //     color: colorScheme == .dark ? Color.black.opacity(0.3) : Color.black.opacity(0.15),
    //     radius: 8, 
    //     x: 0, 
    //     y: 4
    // )
    .padding(.horizontal, 16) // This outer padding positions TopMenuView within its parent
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
