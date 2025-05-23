import AppKit
import SwiftUI

// 分类枚举
enum ClipboardType {
  case text, image, link, color, file
}

struct PasteTypeView: View {
  @State private var isCollapsed: Bool = false
  @State private var selectedTab: ClipboardType = .text

  var body: some View {
    HStack(spacing: 0) {
      IconFolderBtn(isCollapsed: $isCollapsed)
        .padding(.horizontal, 8)

      if !isCollapsed {
        HStack(spacing: 12) {
          ForEach([
            (ClipboardType.text, "text.alignleft", "文本"),
            (ClipboardType.image, "photo", "图片"),
            (ClipboardType.link, "link", "链接"),
            (ClipboardType.color, "circle.grid.cross", "颜色"),
            (ClipboardType.file, "doc", "文件"),
          ], id: \.0) { type, icon, title in
            TypeButton(
              type: type,
              icon: icon,
              title: title,
              selectedTab: $selectedTab
            )
          }
        }
        .padding(.horizontal, 8)
        .transition(.move(edge: .leading).combined(with: .opacity))
      }
    }
    .padding(.vertical, 4)
    .background(
      ZStack {
//         RoundedRectangle(cornerRadius: 16)
        //   .fill(.ultraThinMaterial)
        RoundedRectangle(cornerRadius: 16)
          .fill(Color("PanelBg"))
      }
      .clipShape(RoundedRectangle(cornerRadius: 16)) // 消除外部阴影，使得毛玻璃效果只在内部出现
    )
    .animation(.easeInOut(duration: 0.2), value: isCollapsed)
  }
}

// 折叠/展开按钮
struct IconFolderBtn: View {
  @Binding var isCollapsed: Bool
  @State private var isHovered: Bool = false

  var body: some View {
    Button(action: {
      withAnimation(.easeInOut(duration: 0.2)) {
        isCollapsed.toggle()
      }
    }) {
      Image(systemName: "chevron.left")
        .font(.system(size: 11, weight: .medium))
        .rotationEffect(.degrees(isCollapsed ? 270 : 180)) // 注意这里的旋转方向与侧边栏相反
        .frame(width: 24, height: 24)
        .foregroundColor(isHovered ? .primary : .secondary)
        .background(
          Circle()
            .stroke(Color.secondary.opacity(0.2), lineWidth: 1)
            .background(
              Circle()
                .fill(isHovered ? Color("PanelBg").opacity(0.05) : Color.clear)
            )
        )
    }
    .buttonStyle(PlainButtonStyle())
    .onHover { hovering in
      withAnimation(.easeOut(duration: 0.1)) {
        isHovered = hovering
      }
    }
  }
}

// 毛玻璃效果视图
struct VisualEffectView: NSViewRepresentable {
  let material: NSVisualEffectView.Material
  let blendingMode: NSVisualEffectView.BlendingMode

  func makeNSView(context _: Context) -> NSVisualEffectView {
    let visualEffectView = NSVisualEffectView()
    visualEffectView.material = material
    visualEffectView.blendingMode = blendingMode
    visualEffectView.state = .active
    return visualEffectView
  }

  func updateNSView(_ visualEffectView: NSVisualEffectView, context _: Context) {
    visualEffectView.material = material
    visualEffectView.blendingMode = blendingMode
  }
}

// 预览
struct PasteTypeView_Previews: PreviewProvider {
  static var previews: some View {
    PasteTypeView()
      .frame(width: 600)
      .padding()
      .background(Color.black.opacity(0.8))
      .previewLayout(.sizeThatFits)
  }
}
