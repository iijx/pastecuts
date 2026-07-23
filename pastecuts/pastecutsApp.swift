import AppKit
import SwiftData
import SwiftUI

class AppDelegate: NSObject, NSApplicationDelegate {
  func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool {
    return false
  }
}

// 应用程序主入口，采用 SwiftUI 的 @main 属性标记
@main
struct pastecutsApp: App {
  @NSApplicationDelegateAdaptor(AppDelegate.self) var appDelegate
  
  // 使用 @StateObject 管理窗口管理器的单例实例
  @State private var windowManager = WindowManager.shared
  @State private var persistenceManager = PersistenceManager.shared
  @AppStorage("showInMenuBar") private var showInMenuBar = true

  init() {
    Task { @MainActor in
      AppBootstrap.shared.configure(container: PersistenceManager.shared.container)
    }
  }

  // 应用主场景
  var body: some Scene {
    // 菜单栏图标场景
    MenuBarExtra(isInserted: $showInMenuBar) {
      MenuBarView()
    } label: {
      Image("MenuAppIcon")
            .font(.system(size: 16))
            .foregroundColor(.primary)
    }
    .menuBarExtraStyle(.window)

    Window("Preferences", id: "appPreferencesWindow") {
      SettingsView()
    }
    .modelContainer(persistenceManager.container)
    .windowResizability(.contentSize)
    .defaultAppStorage(.standard)
    .windowToolbarStyle(.unifiedCompact)
    .windowStyle(.hiddenTitleBar)
  }
}

@MainActor
final class AppBootstrap {
  static let shared = AppBootstrap()

  private var configuredContainer: ModelContainer?
  private var hasRunStartupCleanup = false

  private init() {}

  func configure(container: ModelContainer) {
    guard configuredContainer !== container else { return }

    configuredContainer = container
    let context = ModelContext(container)
    AppState.shared.setModelContext(context)
    ClipViewModel.shared.setModelContext(context)
    ClipTagViewModel.shared.setModelContext(context)
    ClipViewModel.shared.startMonitoring()

    if !hasRunStartupCleanup {
      hasRunStartupCleanup = true
      Task {
        await ClipViewModel.shared.cleanupExpiredItems()
      }
    } else {
      Task {
        await ClipViewModel.shared.refreshItems()
      }
    }
  }
}
