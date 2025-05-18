//
//  TagView.swift
//  pastecuts
//
//  Created by huan li on 2025/1/30.
//

import SwiftUI

/// 标签视图组件，用于显示标签
struct TagView: View {
  let name: String
  let color: Color
  let isSelected: Bool
  let onSelect: () -> Void
  
  @State private var isHovered = false

  var body: some View {
    HStack(spacing: 6) {
      Circle()
        .fill(color)
        .frame(width: 12, height: 12)
        
      Text(name)
        .font(.system(size: 13, weight: .medium))
        .lineLimit(1)
    }
    .padding(.horizontal, 10)
    .padding(.vertical, 8)
    .background(
      RoundedRectangle(cornerRadius: 6)
        .fill(isSelected ? Color.white.opacity(0.15) : (isHovered ? Color.white.opacity(0.1) : Color.clear))
    )
    .foregroundColor(isSelected ? .white : .white.opacity(0.8))
    .animation(.easeInOut(duration: 0.2), value: isSelected)
    .animation(.easeInOut(duration: 0.2), value: isHovered)
    .onTapGesture {
      onSelect()
    }
    .onHover { hovering in
      isHovered = hovering
    }
  }
}

/// 可编辑的标签视图组件，支持编辑、删除和颜色修改
struct EditableTagView: View {
  let tag: Tag
  let isEditing: Bool
  let isSelected: Bool
  let onEdit: (String) -> Void
  let onDelete: () -> Void
  let startEditing: () -> Void
  let onColorChange: (Color) -> Void
  let onSelect: () -> Void

  @State private var editingName: String = ""
  @FocusState private var isFocused: Bool

  private func getColorName(_ color: Color) -> String {
    switch color {
    case .blue: return "蓝色"
    case .red: return "红色"
    case .green: return "绿色"
    case .orange: return "橙色"
    case .purple: return "紫色"
    case .pink: return "粉色"
    case .yellow: return "黄色"
    default: return "默认"
    }
  }

  var body: some View {
    Group {
      if isEditing {
        HStack(spacing: 6) {
          Circle()
            .fill(tag.color)
            .frame(width: 12, height: 12)
          TextField("", text: $editingName, onCommit: {
            if !editingName.isEmpty {
              onEdit(editingName)
            }
          })
          .textFieldStyle(PlainTextFieldStyle())
          .font(.system(size: 13))
        }
        .frame(width: 80)
        .padding(.horizontal, 8)
        .padding(.vertical, 8)
        .cornerRadius(6)
        .overlay(
          RoundedRectangle(cornerRadius: 6)
            .stroke(Color("PrimaryBlue"), lineWidth: 2)
        )
        .focused($isFocused)
        .onAppear {
          editingName = tag.name
          isFocused = true
          DispatchQueue.main.asyncAfter(deadline: .now() + 0.1) {
            if let window = NSApplication.shared.keyWindow,
               let fieldEditor = window.fieldEditor(true, for: nil)
            {
              fieldEditor.selectAll(nil)
            }
          }
        }
      } else {
        TagView(
          name: tag.name,
          color: tag.color,
          isSelected: isSelected,
          onSelect: onSelect
        )
        .contextMenu {
          if tag.name != "全部" {
            Button("编辑") { startEditing() }
            Menu("标签颜色") {
              ForEach([Color.blue, Color.red, Color.green, Color.orange, Color.purple, Color.pink, Color.yellow], id: \.self) { color in
                Button(action: {
                  onColorChange(color)
                }) {
                  HStack {
                    Circle()
                      .fill(color)
                      .frame(width: 8, height: 8)
                    Text(getColorName(color))
                  }
                }
              }
            }
            Button("删除", role: .destructive) { onDelete() }
          }
        }
      }
    }
  }
}

/// 简单标签视图，用于显示只读标签
struct SimpleTagView: View {
  let name: String
  
  @State private var isHovered = false

  var body: some View {
    Text(name)
      .font(.system(size: 12))
      .padding(.horizontal, 12)
      .padding(.vertical, 6)
      .background(
        RoundedRectangle(cornerRadius: 12)
          .fill(isHovered ? Color.white.opacity(0.15) : Color.white.opacity(0.1))
      )
      .foregroundColor(.white)
      .onHover { hovering in
        withAnimation(.easeOut(duration: 0.2)) {
          isHovered = hovering
        }
      }
  }
}

#Preview {
  VStack(spacing: 20) {
    TagView(
      name: "示例标签",
      color: .blue,
      isSelected: false,
      onSelect: {}
    )
    
    TagView(
      name: "选中标签",
      color: .green,
      isSelected: true,
      onSelect: {}
    )
    
    SimpleTagView(name: "简单标签")
    
    EditableTagView(
      tag: Tag(name: "可编辑标签", color: .purple),
      isEditing: false,
      isSelected: false,
      onEdit: { _ in },
      onDelete: {},
      startEditing: {},
      onColorChange: { _ in },
      onSelect: {}
    )
  }
  .padding()
  .background(Color.gray.opacity(0.2))
}