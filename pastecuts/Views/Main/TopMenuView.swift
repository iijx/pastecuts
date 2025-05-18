import AppKit
import SwiftUI

struct SearchTextFieldView: View {
  @Binding var searchText: String // 绑定传入的搜索文本
  var body: some View {
    HStack {
      Image(systemName: "magnifyingglass")
      TextField("搜索", text: $searchText)
        .textFieldStyle(.plain)
        .font(.system(size: 16))
        .padding(0)
      if !searchText.isEmpty {
        Image(systemName: "xmark.circle.fill").padding(.vertical, 1).padding(.horizontal, 4).background(Color.white.opacity(0.01)).onTapGesture {
          searchText = ""
        }
      }
    }
    .frame(width: (NSScreen.main?.frame.width ?? 200) * 0.2) // 设置宽度为屏幕宽度的20%
    .padding(.vertical, 8).padding(.horizontal, 12)
    .background(Color.white.opacity(0.1))
    .cornerRadius(6)
    .shadow(radius: 10)
  }
}

struct EditableTagView: View {
  let tag: Tag
  let isEditing: Bool
  let isSelected: Bool // 添加选中状态参数
  let onEdit: (String) -> Void
  let onDelete: () -> Void
  let startEditing: () -> Void
  let onColorChange: (Color) -> Void // 添加颜色修改回调
  let onSelect: () -> Void // 添加选中回调

  @State private var editingName: String = ""
  @State private var showingMenu = false
  @FocusState private var isFocused: Bool

  private func getColorName(_ color: Color) -> String {
    switch color {
    case .blue: return "蓝色"
    case .red: return "红色"
    case .green: return "绿色"
    case .orange: return "橙色"
    case .purple: return "紫色"
    case .pink: return "粉色"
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
        // .onChange(of: isFocused) { focused in
        //     if !focused {
        //         onEdit(editingName)
        //     }
        // }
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
        HStack(spacing: 6) {
          Circle()
            .fill(tag.color)
            .frame(width: 12, height: 12)

          Text(tag.name)
            .font(.system(size: 13, weight: .medium))
            .lineLimit(1)
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 8)
        .background(
          RoundedRectangle(cornerRadius: 6)
            .fill(isSelected ? Color.white.opacity(0.15) : Color.clear)
        )
        .foregroundColor(isSelected ? .white : .white.opacity(0.8))
        .animation(.easeInOut(duration: 0.2), value: isSelected)
        .onTapGesture {
          onSelect()
        }
        .contextMenu {
          if tag.name != "全部" {
            Button("编辑") { startEditing() }
            Menu("标签颜色") {
              ForEach([Color.blue, Color.red, Color.green, Color.orange, Color.purple, Color.pink], id: \.self) { color in
                Button(action: {
                  onColorChange(color) // 使用回调函数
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

struct TopMenuView: View {
  @Binding var searchText: String
  @ObservedObject private var appState = AppState.shared

  private func handleTagEdit(_ tag: Tag, _ newName: String) {
    if let index = appState.tags.firstIndex(where: { $0.id == tag.id }) {
      appState.tags[index].name = newName
    }
    appState.editingTagId = nil
  }

  private func handleTagDelete(_ tag: Tag) {
    if tag.name != "全部" {
      appState.tags.removeAll(where: { $0.id == tag.id })
    }
  }

  private func handleColorChange(_ tag: Tag, _ color: Color) {
    if let index = appState.tags.firstIndex(where: { $0.id == tag.id }) {
      appState.tags[index].color = color
    }
  }

  var body: some View {
    HStack(spacing: 16) {
      // SearchTextFieldView(searchText: $searchText)
      // 在 TopMenuView 中使用
      SearchBar(
        searchText: $searchText,
        onSearchChanged: { _ in
          // 处理搜索文本变化
        }
      )

      ScrollView(.horizontal, showsIndicators: false) {
        HStack(spacing: 8) {
          ForEach(appState.tags) { tag in
            EditableTagView(
              tag: tag,
              isEditing: appState.editingTagId == tag.id,
              isSelected: appState.selectedTagId == tag.id,
              onEdit: { handleTagEdit(tag, $0) },
              onDelete: { handleTagDelete(tag) },
              startEditing: { appState.editingTagId = tag.id },
              onColorChange: { handleColorChange(tag, $0) },
              onSelect: { appState.selectedTagId = appState.selectedTagId == tag.id ? nil : tag.id }
            )
          }

          // 新增标签按钮
          Button(action: {
            let newTag = Tag(name: "新标签", color: .blue)
            appState.tags.append(newTag)
            appState.editingTagId = newTag.id
          }) {
            Image(systemName: "plus")
              .font(.system(size: 14))
              .foregroundColor(.secondary)
              .frame(width: 24, height: 24)
          }
          .buttonStyle(PlainButtonStyle())
        }
        .padding(.vertical, 4)
      }
      .frame(maxWidth: .infinity)

      Spacer()
    }.onAppear {
      if let firstTag = appState.tags.first {
        appState.selectedTagId = firstTag.id
      }
    }
  }
}

struct TagView: View {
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

extension NSTextField {
  override open var focusRingType: NSFocusRingType {
    get {
      return .none
    }
    set {}
  }
}
