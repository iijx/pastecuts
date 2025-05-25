import SwiftUI

struct TagItemView: View {
  var onEdit: () -> Void // Closure to be called when edit is triggered
  let tag: Tag
  // Removed: var onEdit: () -> Void - it's added above the tag property now
  @ObservedObject private var tagViewModel = TagViewModel.shared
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
      tagViewModel.selectedTagId = tag.id
    }
    .onHover { hovering in
      isHovering = hovering
    }
    .contextMenu {
      Button("编辑") {
        onEdit() // Call the onEdit closure
      }

      if tag.type != TagType.appDefault {
        Button("删除") {
          // 确认删除
          tagViewModel.removeTag(id: tag.id)
        }
      }
    }
  }

  private var isSelected: Bool {
    tagViewModel.selectedTagId == tag.id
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
