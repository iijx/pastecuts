//
//  ContentView.swift
//  pastecuts
//
//  Created by huan li on 2025/1/30.
//

import SwiftUI

struct ContentView: View {
  // MARK: - 属性

  @StateObject private var clipViewModel = ClipViewModel.shared
  @StateObject private var clipTagViewModel = ClipTagViewModel.shared
  @State private var searchText: String = ""
  @State private var selectedClipTagId: UUID? = nil

  // MARK: - 视图

  var body: some View {
    mainContentArea
      .onAppear(perform: setupInitialState)
  }

  // MARK: - 子视图

  // private var sidebarView: some View {
  //   LeftMenuView()
  // }
  private var mainContentArea: some View {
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
        VStack(spacing: 16) {
          // 顶部菜单
          TopMenuView(searchText: $searchText)

          // 主内容视图
          MainView(searchText: $searchText)
        }
        .padding(EdgeInsets(top: 8, leading: 0, bottom: 16, trailing: 0))
    }
  }

  // MARK: - 辅助方法
  private func setupInitialState() {
    clipTagViewModel.loadClipTags()
    selectedClipTagId = clipTagViewModel.clipTags.first?.id
    clipViewModel.startMonitoring()
  }
}

#Preview {
  ContentView()
}
