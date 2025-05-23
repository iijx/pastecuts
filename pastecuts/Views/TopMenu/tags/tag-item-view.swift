import SwiftUI

struct TagItemView: View {
  let tag: Tag
  @ObservedObject private var appState = AppState.shared
  @State private var isHovering = false
  @Environment(\.colorScheme) private var colorScheme

  var body: some View {
    HStack(spacing: 6) {
      Circle()
        .fill(tag.color)
        .frame(width: 8, height: 8)

      Text(tag.name)
        .font(.system(size: 13, weight: .medium))
        .lineLimit(1)
    }
    .padding(.horizontal, 12)
    .padding(.vertical, 6)
    .background(
      RoundedRectangle(cornerRadius: 6)
        .fill(backgroundMaterial)
    )
    .overlay(
      RoundedRectangle(cornerRadius: 6)
        .stroke(isSelected ? tag.color.opacity(0.8) : Color.clear, lineWidth: 1.5)
    )
    .contentShape(Rectangle())
    .onTapGesture {
      appState.selectedTagId = appState.selectedTagId == tag.id ? nil : tag.id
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

  private var backgroundMaterial: Material {
    if isSelected {
      return colorScheme == .dark ? .ultraThickMaterial : .thickMaterial
    } else if isHovering {
      return colorScheme == .dark ? .thickMaterial : .regularMaterial
    } else {
      return colorScheme == .dark ? .ultraThinMaterial : .thinMaterial
    }
  }
}
