import SwiftUI
import SwiftData

struct ClipTagItemView: View {
  var onEdit: () -> Void // Closure to be called when edit is triggered
  var onRemove: () -> Void // Closure to be called when remove is triggered
  var readonly: Bool
  let clipTag: ClipTag
  var appState = AppState.shared
  @State private var isHovering = false
  @Environment(\.colorScheme) private var colorScheme

  var body: some View {
    HStack(spacing: 8) {
      Circle()
        .fill(clipTag.color)
        .frame(width: 12, height: 12)

      Text(clipTag.name)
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
      appState.selectedClipTagId = clipTag.id
    }
    .onHover { hovering in
      isHovering = hovering
    }
    .contextMenu(menuItems: {
      if !readonly {
        Button("编辑") {
          onEdit()
        }
        Button("删除") {
          onRemove()
        }
      }
    })
  }

  private var isSelected: Bool {
    appState.selectedClipTagId == clipTag.id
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
