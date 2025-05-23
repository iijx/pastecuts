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
      RoundedRectangle(cornerRadius: 16)
          .fill(
              colorScheme == .dark 
                  ? Color.black.opacity(0.3)
                  : Color.white.opacity(0.7)
          )
          .background(
              RoundedRectangle(cornerRadius: 16)
                  .fill(.ultraThinMaterial)
          )
  }
  
  var overlayView: some View {
      RoundedRectangle(cornerRadius: 16)
          .stroke(
              colorScheme == .dark 
                  ? Color.white.opacity(0.15)
                  : Color.black.opacity(0.1),
              lineWidth: 0.5
          )
  }
  
  var body: some View {
    HStack {
      Image(systemName: "magnifyingglass")
        .foregroundColor(colorScheme == .dark ? .white.opacity(0.6) : .black.opacity(0.5))
        .font(.system(size: 18, weight: .medium))
        .padding(.leading, 4)
      TextField(placeholder, text: $searchText)
        .textFieldStyle(.plain)
        .font(.system(size: 15))
        .padding(.vertical, 6)
        .padding(.horizontal, 2)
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
            .foregroundColor(colorScheme == .dark ? .white.opacity(0.5) : .black.opacity(0.4))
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
    .frame(width: (NSScreen.main?.frame.width ?? 1000) * 0.2, height: 38)
    .padding(.horizontal, 10)
    .background(backgroundView)
    .overlay(overlayView)
    .shadow(
        color: colorScheme == .dark 
            ? Color.black.opacity(0.3)
            : Color.black.opacity(0.08),
        radius: colorScheme == .dark ? 8 : 4,
        x: 0,
        y: colorScheme == .dark ? 3 : 2
    )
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