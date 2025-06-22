import AppKit
import SwiftData
import SwiftUI

// 应用程序主入口，采用 SwiftUI 的 @main 属性标记
@main
struct pastecutsApp: App {
  // 使用 @StateObject 管理窗口管理器的单例实例
  @State private var windowManager = WindowManager.shared

  // 应用主场景
  var body: some Scene {
    // 菜单栏图标场景
    MenuBarExtra {
      // windowManager.toggleWindow()
      // 空内容，因为左键点击直接显示剪贴板，右键点击弹出菜单
      // EmptyView()
      MenuBarView()
    } label: {
      Image(systemName: "doc.on.clipboard")
            .font(.system(size: 16))
            .foregroundColor(.primary)
    }
    .menuBarExtraStyle(.window)

    Window("Preferences", id: "appPreferencesWindow") {
      SettingsView()
    }
    .windowResizability(.contentSize)
    .defaultAppStorage(.standard)
    .windowToolbarStyle(.unifiedCompact)
    .windowStyle(.hiddenTitleBar)

    // 这才是真正的设置窗口，通过 ID 打开
    // WindowGroup(id: "settings-window") {
    // }
    // .windowResizability(.contentSize)
    // .defaultAppStorage(.standard)
    // .windowToolbarStyle(.unifiedCompact)
    // .windowStyle(.hiddenTitleBar)
  }
}