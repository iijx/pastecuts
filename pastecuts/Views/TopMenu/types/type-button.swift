import AppKit
import SwiftUI

// 水平布局的类型按钮
struct TypeButton: View {
  let type: ClipboardType
  let icon: String
  let title: String
  @Binding var selectedTab: ClipboardType
  @State private var isHovered: Bool = false

  var body: some View {
    Button(action: {
      withAnimation(.easeInOut(duration: 0.2)) {
        selectedTab = type
      }
    }) {
      Text(title)
        .font(.system(size: 13))
        .foregroundColor(.primary)
        .padding(.vertical, 8)
        .padding(.horizontal, 14)
        .background(
          ZStack {
            // 选中状态使用毛玻璃效果
            VisualEffectView(material: .hudWindow, blendingMode: .behindWindow)
              .clipShape(RoundedRectangle(cornerRadius: 8))
              .opacity(selectedTab == type ? 1.0 : (isHovered ? 0.8 : 0.01))
          }
        )
        .foregroundColor(.secondary)
    }
    .buttonStyle(PlainButtonStyle())
    .onHover { hovering in
      withAnimation(.easeIn(duration: 0.1)) {
        isHovered = hovering
      }
    }
  }
}