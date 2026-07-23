import SwiftData
import SwiftUI

struct ClipTagBarView: View {
  // 默认标签，使用计算属性确保每次获取时都是新的实例
  private var appState = AppState.shared

  private var clipTagViewModel = ClipTagViewModel.shared;

  @State var showClipTagModalView: Bool = false
  @State private var currentClipTagForEditView: ClipTag? = nil
  @State private var isAddingMode: Bool = true // true for Add, false for Edit

  @Environment(\.colorScheme) private var colorScheme

  var body: some View {
    ScrollView(.horizontal, showsIndicators: false) {
      HStack(spacing: 16) {
        ClipTagItemView(
          onEdit: {},
          onRemove: {},
          readonly: true,
          clipTag: ClipTag.DefaultTag,
        )
        ForEach(clipTagViewModel.allTags) { clipTag in
          ClipTagItemView(
            onEdit: {
              self.currentClipTagForEditView = clipTag
              self.isAddingMode = false
              self.showClipTagModalView = true
            },
            onRemove: {
              clipTagViewModel.removeClipTag(clipTag)
            },
            readonly: false,
            clipTag: clipTag
          )
        }
        addButton
      }
      .padding(.horizontal, 8)
      .padding(.vertical, 7)
      .animation(.spring(response: 0.5, dampingFraction: 0.7), value: clipTagViewModel.allTags.count)
    }
    .frame(maxHeight: .infinity)
    // .background(Material.ultraThinMaterial)
    // .clipShape(RoundedRectangle(cornerRadius: 16)) // 消除外部阴影，使得毛玻璃效果只在内部出现
    .sheet(isPresented: $showClipTagModalView) {
      ClipTagModalView(isPresented: $showClipTagModalView,
                       isAdding: isAddingMode,
                       clipTagToEdit: currentClipTagForEditView)
    }
  }

  private var addButton: some View {
    Button(action: {
      self.isAddingMode = true
      self.currentClipTagForEditView = nil
      self.showClipTagModalView = true
    }) {
      Image(systemName: "plus")
        .font(.system(size: 12, weight: .semibold))
        .foregroundColor(.primary)
        .frame(width: 30, height: 32)
        .glassControl(RoundedRectangle(cornerRadius: 12, style: .continuous))
    }
    .buttonStyle(PlainButtonStyle())
    .help("添加新标签")
  }
}
