import AppKit
import SwiftData
import SwiftUI

// 应用程序主入口，采用 SwiftUI 的 @main 属性标记
@main
struct pastecutsApp: App {
  // 使用 @StateObject 管理窗口管理器的单例实例
  @State private var windowManager = WindowManager.shared

  // 应用主场景，这里用 Settings 场景来承载主逻辑（隐藏主窗口，直接用自定义窗口）
  var body: some Scene {
    Settings {
      // EmptyView 作为占位，onAppear 时显示自定义 Panel
      EmptyView().onAppear {
        DispatchQueue.main.async {
          windowManager.showWindow() // 启动时显示 Panel
        }
      }
    }

    // 设置窗口应该作为独立的Scene，与Settings并列
    WindowGroup(id: "settings") {
      SettingsView() as SettingsView
    }
    .windowResizability(.contentSize)  // 窗口大小固定为内容大小
    .defaultAppStorage(.standard)
    .windowToolbarStyle(.unifiedCompact)
    .windowStyle(.hiddenTitleBar)      // 添加这行：隐藏标题栏
  }
}