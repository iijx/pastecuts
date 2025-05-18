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
  
  var body: some View {
    HStack {
      Image(systemName: "magnifyingglass")
        .foregroundColor(.white.opacity(0.6))
      
      TextField(placeholder, text: $searchText)
        .textFieldStyle(.plain)
        .font(.system(size: 16))
        .padding(0)
        .foregroundColor(.white)
        .onChange(of: searchText) { newValue in
          onSearchChanged?(newValue)
        }
      
      if !searchText.isEmpty {
        Button(action: {
          searchText = ""
          onSearchChanged?("")
        }) {
          Image(systemName: "xmark.circle.fill")
            .foregroundColor(.white.opacity(0.6))
        }
        .buttonStyle(PlainButtonStyle())
        .padding(.vertical, 1)
        .padding(.horizontal, 4)
        .background(Color.white.opacity(0.01))
      }
    }
    .frame(width: (NSScreen.main?.frame.width ?? 200) * 0.2) // 设置宽度为屏幕宽度的20%
    .padding(.vertical, 8)
    .padding(.horizontal, 12)
    .background(Color.white.opacity(0.1))
    .cornerRadius(6)
    .shadow(color: Color.black.opacity(0.1), radius: 4, x: 0, y: 2)
  }
}

/// 搜索栏的预览
#Preview {
  ZStack {
    Color.gray.opacity(0.8).edgesIgnoringSafeArea(.all)
    VStack(spacing: 20) {
      SearchBar(searchText: .constant(""))
      SearchBar(searchText: .constant("测试搜索"))
    }
    .padding()
  }
}