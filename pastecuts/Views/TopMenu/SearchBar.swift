//
//  SearchBar.swift
//  pastecuts
//
//  Created by huan li on 2025/1/30.
//

import SwiftUI

/// 搜索栏组件，提供搜索输入和清除功能
struct SearchBar: View {
  @Binding var searchText: String
  var placeholder: String = "搜索"
  var onSearchChanged: ((String) -> Void)? = nil
  @Environment(\.colorScheme) private var colorScheme
  
  var backgroundView: some View {
    RoundedRectangle(cornerRadius: PastecutsTheme.controlCorner, style: .continuous)
      .fill(colorScheme == .dark ? Color.white.opacity(0.08) : Color.white.opacity(0.55))
      .background(RoundedRectangle(cornerRadius: PastecutsTheme.controlCorner, style: .continuous).fill(.thinMaterial))
  }
  
  var overlayView: some View {
    RoundedRectangle(cornerRadius: PastecutsTheme.controlCorner, style: .continuous)
      .stroke(PastecutsTheme.stroke(colorScheme), lineWidth: 0.7)
  }
  
  var body: some View {
    HStack {
      Image(systemName: "magnifyingglass")
        .foregroundColor(PastecutsTheme.secondaryText(colorScheme))
        .font(.system(size: 15, weight: .semibold))
        .padding(.leading, 4)
      TextField(placeholder, text: $searchText)
        .textFieldStyle(.plain)
        .font(.system(size: 14, weight: .medium))
        .padding(.horizontal, 2)
        .frame(maxHeight: .infinity)
        .foregroundColor(.primary)
        .onChange(of: searchText) {
          onSearchChanged?(searchText)
        }
      if !searchText.isEmpty {
        Button(action: {
          searchText = ""
          onSearchChanged?("")
        }) {
          Image(systemName: "xmark.circle.fill")
            .foregroundColor(PastecutsTheme.secondaryText(colorScheme))
            .font(.system(size: 16, weight: .medium))
        }
        .buttonStyle(PlainButtonStyle())
        .padding(.vertical, 2)
        .padding(.horizontal, 6)
        .background(
          Circle()
            .fill(colorScheme == .dark ? Color.white.opacity(0.1) : Color.black.opacity(0.05))
        )
        .onHover { isHovered in
          // 可以添加悬停效果
        }
      }
    }
    .frame(width: min(max((NSScreen.main?.frame.width ?? 1000) * 0.2, 220), 360), height: 38)
    .padding(.horizontal, 10)
    .background(backgroundView)
    .overlay(overlayView)
    .shadow(color: PastecutsTheme.shadow(colorScheme).opacity(0.35), radius: 6, x: 0, y: 3)
  }
}

/// 搜索栏的预览
#Preview {
  ZStack {
    // 模拟半透明毛玻璃背景
    LinearGradient(
      colors: [Color.blue.opacity(0.3), Color.purple.opacity(0.3)],
      startPoint: .topLeading,
      endPoint: .bottomTrailing
    )
    .background(.ultraThinMaterial)
    .edgesIgnoringSafeArea(.all)
    
    VStack(spacing: 20) {
      SearchBar(searchText: .constant(""))
      SearchBar(searchText: .constant("测试搜索"))
    }
    .padding()
  }
  .preferredColorScheme(.light)
}

#Preview("Dark Mode") {
  ZStack {
    // 模拟半透明毛玻璃背景
    LinearGradient(
      colors: [Color.blue.opacity(0.3), Color.purple.opacity(0.3)],
      startPoint: .topLeading,
      endPoint: .bottomTrailing
    )
    .background(.ultraThinMaterial)
    .edgesIgnoringSafeArea(.all)
    
    VStack(spacing: 20) {
      SearchBar(searchText: .constant(""))
      SearchBar(searchText: .constant("测试搜索"))
    }
    .padding()
  }
  .preferredColorScheme(.dark)
}
