import SwiftUI

struct TagBarView: View {
  @ObservedObject private var tagViewModel = TagViewModel.shared

  @State private var showTagModalView: Bool = false
  @State private var currentTagForEditView: Tag? = nil
  @State private var isAddingMode: Bool = true // true for Add, false for Edit

  @Environment(\.colorScheme) private var colorScheme

  var body: some View {
    ScrollView(.horizontal, showsIndicators: false) {
      HStack(spacing: 16) {
        ForEach(tagViewModel.tags) { tag in
          TagItemView(onEdit: {
            self.currentTagForEditView = tag
            self.isAddingMode = false
            self.showTagModalView = true
          }, tag: tag)
        }
        addButton
      }
      .padding(.horizontal, 12)
      .padding(.vertical, 8)
    }
    .frame(maxHeight: .infinity)
    // .background(Material.ultraThinMaterial)
    // .clipShape(RoundedRectangle(cornerRadius: 16)) // 消除外部阴影，使得毛玻璃效果只在内部出现
    .sheet(isPresented: $showTagModalView) {
      TagModalView(isPresented: $showTagModalView, 
                  isAdding: isAddingMode, 
                  tagToEdit: currentTagForEditView)
    }
  }

  private var addButton: some View {
    Button(action: {
      self.isAddingMode = true
      self.currentTagForEditView = nil
      self.showTagModalView = true
    }) {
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
