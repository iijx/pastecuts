//
//  ContentView.swift
//  pastecuts
//
//  Created by huan li on 2025/1/30.
//

import SwiftData
import SwiftUI


struct ContentView: View {
  @State private var persistenceManager = PersistenceManager.shared

  var body: some View {
    AppContentView()
      .modelContainer(persistenceManager.container)
  }
}


struct AppContentView: View {

  @State private var clipViewModel = ClipViewModel.shared
  @State private var clipTagViewModel = ClipTagViewModel.shared
  @State private var appState = AppState.shared

  @Environment(\.modelContext) private var modelContext
  @State private var container: ModelContainer?

  var body: some View {
    ZStack {
      // Layer 1: Frosted glass effect for content behind the window
      VisualEffectView(material: .hudWindow, blendingMode: .behindWindow)
        .edgesIgnoringSafeArea(.all) // Cover entire window area

      // Layer 2: Primary background color with slight transparency
      // Adjust opacity (e.g., 0.9 to 0.98) to control how much blur shows through.
      // Higher opacity means more solid AppBg, less visible blur.
      Color("AppBg")
        .opacity(0.7) // Example: 95% opaque AppBg, 5% blur visibility
        .edgesIgnoringSafeArea(.all)

      // Layer 3: Actual content
      VStack(spacing: 8) {
        // 顶部菜单
        TopMenuView()

        // 主内容视图
        MainView()
      }
      .padding(EdgeInsets(top: 8, leading: 0, bottom: 8, trailing: 0))
    }
    .onAppear(perform: setupInitialState)
  }


  private func setupInitialState() {
    clipViewModel.startMonitoring()
    appState.setModelContext(modelContext)
    clipViewModel.setModelContext(modelContext)
    clipTagViewModel.setModelContext(modelContext)
    
    // 应用启动时清理过期的剪贴板数据
    Task {
      await clipViewModel.cleanupExpiredItems()
    }
  }
}

#Preview {
  ContentView()
}
