import SwiftUI

struct AddTagView: View {
  @Binding var isPresented: Bool
  @State private var tagName = ""
  @State private var tagColor = Color.blue
  @ObservedObject private var appState = AppState.shared
  @Environment(\.colorScheme) private var colorScheme

  private let colors: [Color] = [
    .blue, .red, .green, .orange, .purple, .pink, .yellow, .gray,
  ]

  var body: some View {
    VStack(spacing: 20) {
      Text("添加新标签")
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
          isPresented = false
        }
        .keyboardShortcut(.escape, modifiers: [])

        Button("添加") {
          if !tagName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            let newTag = Tag(name: tagName, color: tagColor)
            appState.tags.append(newTag)
            appState.selectedTagId = newTag.id
            isPresented = false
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
