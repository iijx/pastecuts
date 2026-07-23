import AppKit
import SwiftUI
import SwiftData

struct ClipTypeView: View {
  @Namespace private var tabNamespace // Namespace for matched geometry effect
  @State private var isCollapsed: Bool = false
  @State var appState = AppState.shared
  @Environment(\.colorScheme) private var colorScheme

  // Define tab items for clarity and to pass to ForEach
  private let tabItems: [(type: FilterClipType, icon: String, title: String)] = [
    (.all, "square.grid.2x2", "全部"),
    (.displayType(.text), "text.word.spacing", "文本"),
    (.displayType(.code), "chevron.left.forwardslash.chevron.right", "代码"),
    (.displayType(.image), "photo", "图片"),
    (.displayType(.link), "link", "链接"),
    (.displayType(.color), "paintpalette", "颜色"),
    (.displayType(.file), "doc", "文件"),
  ]

  var body: some View {
    HStack(spacing: 0) {
      IconFolderBtn(isCollapsed: $isCollapsed)
        .padding(.leading, 4)
        .padding(.trailing, isCollapsed ? 4 : 2)

      if !isCollapsed {
        HStack(spacing: 4) {
          ForEach(tabItems, id: \.0) { item in
            TypeButton(
              type: item.type,
              icon: item.icon,
              title: item.title,
              selectedTab: $appState.selectedClipType,
              namespace: tabNamespace, // Pass namespace
              isActive: appState.selectedClipType == item.type // Pass isActive state
            )
          }
        }
        .padding(4)
        .background(
          // The visible slider that animates its frame
          RoundedRectangle(cornerRadius: PastecutsTheme.controlCorner, style: .continuous)
            .fill(PastecutsTheme.activeTint(colorScheme))
            .background(RoundedRectangle(cornerRadius: PastecutsTheme.controlCorner, style: .continuous).fill(.thinMaterial))
            .matchedGeometryEffect(
              id: appState.selectedClipType, // ID matches the selected ClipType
              in: tabNamespace,
              properties: .frame,
              isSource: false // This view is the destination, it animates to the source's frame
            )
        )
        .foregroundColor(.secondary)
        .transition(.move(edge: .leading).combined(with: .opacity))
      }
    }
    // .padding(.vertical, 4)
//     .background(
//       ZStack {
// //         RoundedRectangle(cornerRadius: 16)
//         //   .fill(.ultraThinMaterial)
//         RoundedRectangle(cornerRadius: 16)
//           .fill(Color("PanelBg"))
//       }
//       .clipShape(RoundedRectangle(cornerRadius: 16)) // 消除外部阴影，使得毛玻璃效果只在内部出现
    // )
    .animation(.easeInOut(duration: 0.3), value: isCollapsed) // Animation for collapse/expand
    .animation(.interactiveSpring(response: 0.3, dampingFraction: 0.7, blendDuration: 0.3), value: appState.selectedClipType) // Animation for tab selection
  }
}

// 折叠/展开按钮
struct IconFolderBtn: View {
  @Binding var isCollapsed: Bool
  @State private var isHovered: Bool = false
  @Environment(\.colorScheme) private var colorScheme

  var body: some View {
    Button(action: {
      withAnimation(.easeInOut(duration: 0.2)) {
        isCollapsed.toggle()
      }
    }) {
      Image(systemName: "chevron.left")
        .font(.system(size: 11, weight: .semibold))
        .rotationEffect(.degrees(isCollapsed ? 270 : 180)) // 注意这里的旋转方向与侧边栏相反
        .frame(width: 28, height: 32)
        .foregroundColor(isHovered ? .primary : PastecutsTheme.secondaryText(colorScheme))
        .glassControl(RoundedRectangle(cornerRadius: 12, style: .continuous), isActive: isHovered)
    }
    .buttonStyle(PlainButtonStyle())
    .onHover { hovering in
      withAnimation(.easeOut(duration: 0.1)) {
        isHovered = hovering
      }
    }
  }
}

// 预览
struct ClipTypeView_Previews: PreviewProvider {
  static var previews: some View {
    ClipTypeView()
      .frame(width: 600)
      .padding()
      .background(Color.black.opacity(0.8))
      .previewLayout(.sizeThatFits)
  }
}
