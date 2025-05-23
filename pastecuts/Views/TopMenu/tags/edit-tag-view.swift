import SwiftUI

struct EditTagView: View {
  @ObservedObject private var appState = AppState.shared
  @State private var tagName: String
  @State private var tagColor: Color
  @Environment(\.colorScheme) private var colorScheme

  private let colors: [Color] = [
    .blue, .red, .green, .orange, .purple, .pink, .yellow, .gray,
  ]

  init(tag: Tag) {
    _tagName = State(initialValue: tag.name)
    _tagColor = State(initialValue: tag.color)
  }

  var body: some View {
    VStack(spacing: 20) {
      Text("编辑标签")
        .font(.headline)

      TextField("标签名称", text: $tagName)
        .textFieldStyle(RoundedBorderTextFieldStyle())
        .frame(width: 250)

      VStack(alignment: .leading, spacing: 8) {
        Text("选择颜色")
          .font(.subheadline)

        LazyVGrid(columns: [GridItem(.adaptive(minimum: 30))], spacing: 12) {
          ForEach(colors, id: \.self) { color in
            Circle()
              .fill(color)
              .frame(width: 24, height: 24)
              .overlay(
                Circle()
                  .stroke(color == tagColor ? Color.white : Color.clear, lineWidth: 2)
              )
              .overlay(
                Circle()
                  .stroke(colorScheme == .dark ? Color.white.opacity(0.2) : Color.black.opacity(0.1), lineWidth: 1)
              )
              .onTapGesture {
                tagColor = color
              }
          }
        }
      }

      HStack(spacing: 16) {
        Button("取消") {
          appState.isEditingTag = false
        }
        .keyboardShortcut(.escape, modifiers: [])

        Button("保存") {
          if !tagName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty,
             let index = appState.tags.firstIndex(where: { $0.id == appState.editingTag?.id })
          {
            appState.tags[index].name = tagName
            appState.tags[index].color = tagColor
            appState.isEditingTag = false
            appState.editingTag = nil
          }
        }
        .keyboardShortcut(.return, modifiers: [])
        .disabled(tagName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
      }
    }
    .padding(24)
    .background(Material.ultraThickMaterial)
    .cornerRadius(12)
    .shadow(color: Color.black.opacity(0.2), radius: 10, x: 0, y: 0)
    .frame(width: 300)
  }
}
