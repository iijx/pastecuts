import SwiftUI

struct TagItemView: View {
  let tag: Tag
  @ObservedObject private var appState = AppState.shared
  @State private var isHovering = false
  @Environment(\.colorScheme) private var colorScheme

  var body: some View {
    HStack(spacing: 8) {
      Circle()
        .fill(tag.color)
        .frame(width: 8, height: 8)

      Text(tag.name)
        .font(.system(size: 13, weight: .medium))
        .foregroundColor(.primary)
        .lineLimit(1)
    }
    .padding(.horizontal, 12)
    .frame(maxHeight: .infinity)
    .background(
      RoundedRectangle(cornerRadius: 16)
        .fill(isSelected ? Color("ActiveBg") : (isHovering ? Color("ActiveBg").opacity(0.4) : Color.clear))
    )
    .contentShape(Rectangle())
    .onTapGesture {
      appState.selectedTagId = tag.id
    }
    .onHover { hovering in
      isHovering = hovering
    }
    .contextMenu {
      Button("编辑标签") {
        // 显示编辑弹窗
        appState.editingTag = tag
        appState.isEditingTag = true
      }

      if tag.name != "全部" {
        Button("删除标签") {
          // 确认删除
          appState.tagToDelete = tag
          appState.showingDeleteConfirmation = true
        }
      }
    }
  }

  private var isSelected: Bool {
    appState.selectedTagId == tag.id
  }

  // private var backgroundMaterial: Material {
  //   if isSelected {
  //     return colorScheme == .dark ? .ultraThickMaterial : .thickMaterial
  //   } else if isHovering {
  //     return colorScheme == .dark ? .thickMaterial : .regularMaterial
  //   } else {
  //     return colorScheme == .dark ? .ultraThinMaterial : .thinMaterial
  //   }
  // }
}
