import SwiftUI

struct TagBarView: View {
  @ObservedObject private var appState = AppState.shared
  @State private var isAddingTag = false
  @State private var newTagName = ""
  @State private var newTagColor = Color.blue
  @Environment(\.colorScheme) private var colorScheme

  var body: some View {
    ScrollView(.horizontal, showsIndicators: false) {
      HStack(spacing: 16) {
        ForEach(appState.tags) { tag in
          TagItemView(tag: tag)
        }
        addButton
      }
      .padding(.horizontal, 12)
      .padding(.vertical, 8)
    }
    .frame(maxHeight: .infinity)
    // .background(Material.ultraThinMaterial)
    // .clipShape(RoundedRectangle(cornerRadius: 16)) // 消除外部阴影，使得毛玻璃效果只在内部出现
    .sheet(isPresented: $isAddingTag) {
      AddTagView(isPresented: $isAddingTag)
    }
  }

  private var addButton: some View {
    Button(action: { isAddingTag = true }) {
      Image(systemName: "plus")
        .font(.system(size: 12, weight: .medium))
        .foregroundColor(colorScheme == .dark ? .white : .black)
        .frame(width: 24, height: 24)
        .background(colorScheme == .dark ? Color.white.opacity(0.2) : Color.black.opacity(0.1))
        .clipShape(Circle())
    }
    .buttonStyle(PlainButtonStyle())
    .help("添加新标签")
  }
}
