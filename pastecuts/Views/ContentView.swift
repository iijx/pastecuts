//
//  ContentView.swift
//  pastecuts
//
//  Created by huan li on 2025/1/30.
//

import SwiftUI

struct ContentView: View {
  // MARK: - 属性

  @StateObject private var clipboardViewModel = ClipboardViewModel.shared
  @StateObject private var tagViewModel = TagViewModel.shared
  @State private var searchText: String = ""
  @State private var selectedTagId: UUID? = nil

  // MARK: - 视图

  var body: some View {
    // HStack(spacing: 0) {
    //   // 左侧菜单
    //   sidebarView
    //   // 主内容区域
    // }
    mainContentArea
      .frame(maxWidth: .infinity, maxHeight: .infinity)
      .onAppear(perform: setupInitialState)
  }

  // MARK: - 子视图

  // private var sidebarView: some View {
  //   LeftMenuView()
  // }
  private var mainContentArea: some View {
    VStack(spacing: 16) {
      // 顶部菜单
      TopMenuView(searchText: $searchText)
        .frame(maxWidth: .infinity)

      // 主内容视图
      MainView(searchText: $searchText)
        .frame(maxHeight: .infinity)
    }
    .padding(EdgeInsets(top: 16, leading: 0, bottom: 16, trailing: 0))
    .frame(maxWidth: .infinity, maxHeight: .infinity)
    // .shadow(radius: 10)
    // .background(
    //   VisualEffectView(material: .hudWindow, blendingMode: .behindWindow)
    // )
    // .background(Color.red)
  }

  // MARK: - 辅助方法
  private func setupInitialState() {
    tagViewModel.loadTags()
    selectedTagId = tagViewModel.tags.first?.id
    clipboardViewModel.startMonitoring()
  }
}

#Preview {
  ContentView()
}
