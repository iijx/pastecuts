import SwiftUI

// 现代化的设置窗口视图
struct SettingsView: View {
  @State private var selectedTab = 0

  var body: some View {
    HStack(spacing: 0) {
      sidebarView
      Rectangle()
        .fill(Color.gray.opacity(0.3))
        .frame(width: 1)
        .ignoresSafeArea(.all, edges: .top) // 自定义分割线
      contentView
    }
    .frame(minWidth: 400, minHeight: 500) // 将 minWidth 从 500 改为 400
  }

  // MARK: - 子视图

  private var sidebarView: some View {
    VStack(spacing: 4) {
      ForEach(0 ..< 4) { index in
        navigationButton(for: index)
      }
      Spacer()
    }
    .padding(.top, 16)
    .padding(.horizontal, 8)
    .frame(width: 180)
  }

  private func navigationButton(for index: Int) -> some View {
    Button(action: {
      selectedTab = index
    }) {
      buttonContent(for: index)
    }
    .buttonStyle(PlainButtonStyle())
  }

  private func buttonContent(for index: Int) -> some View {
    HStack {
      Image(systemName: tabIcon(for: index))
        .frame(width: 18)
      Text(tabTitle(for: index))
        .font(.system(size: 14))
      Spacer()
    }
    .padding(.horizontal, 8)
    .padding(.vertical, 10)
    .background(buttonBackground(for: index))
    .foregroundColor(buttonForeground(for: index))
    .cornerRadius(8) // 添加8像素圆角
    .contentShape(Rectangle())
  }

  private func buttonBackground(for index: Int) -> Color {
    selectedTab == index ? Color.accentColor : Color.clear
  }

  private func buttonForeground(for index: Int) -> Color {
    selectedTab == index ? .white : .secondary
  }

  private var contentView: some View {
    Group {
      switch selectedTab {
      case 0:
        GeneralSettingsView()
      case 1:
        ClipboardSettingsView()
      case 2:
        ShortcutsSettingsView()
      case 3:
        AboutView()
      default:
        GeneralSettingsView()
      }
    }
    .frame(maxWidth: .infinity, maxHeight: .infinity)
    // .background(Color(NSColor.windowBackgroundColor))
  }

  // MARK: - Tab配置

  private func tabIcon(for index: Int) -> String {
    switch index {
    case 0: return "gear"
    case 1: return "doc.on.clipboard"
    case 2: return "keyboard"
    case 3: return "info.circle"
    default: return "gear"
    }
  }

  private func tabTitle(for index: Int) -> String {
    switch index {
    case 0: return "通用"
    case 1: return "剪贴板"
    case 2: return "快捷键"
    case 3: return "关于"
    default: return "通用"
    }
  }
}

#if DEBUG
  struct SettingsView_Previews: PreviewProvider {
    static var previews: some View {
      SettingsView()
    }
  }
#endif
