import SwiftData
import SwiftUI

struct ClipTagBarView: View {
  // 默认标签，使用计算属性确保每次获取时都是新的实例
  static var DefaultTag: ClipTag {
    ClipTag(name: "全部", colorHex: "#007AFF") // 使用系统默认的蓝色作为默认标签颜色
  }
  @State var appState = AppState.shared
  @Environment(\.modelContext) private var modelContext

  @Query(sort: \ClipTag.name, animation: .default) var clipTags: [ClipTag]

  @State private var showClipTagModalView: Bool = false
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
          clipTag: ClipTagBarView.DefaultTag,
        )
        ForEach(clipTags) { clipTag in
          ClipTagItemView(
            onEdit: {
              self.currentClipTagForEditView = clipTag
              self.isAddingMode = false
              self.showClipTagModalView = true
            },
            onRemove: {
              self.modelContext.delete(clipTag)
              try? self.modelContext.save()
              self.appState.selectedClipTagId = clipTags.first?.id ?? UUID()
            }, 
            readonly: false,
            clipTag: clipTag
          )
        }
        addButton
      }
      .padding(.horizontal, 12)
      .padding(.vertical, 8)
    }
    .frame(maxHeight: .infinity)
    // .background(Material.ultraThinMaterial)
    // .clipShape(RoundedRectangle(cornerRadius: 16)) // 消除外部阴影，使得毛玻璃效果只在内部出现
    .sheet(isPresented: $showClipTagModalView) {
      ClipTagModalView(isPresented: $showClipTagModalView,
                       isAdding: isAddingMode,
                       clipTagToEdit: currentClipTagForEditView)
    }
    .onAppear {
      appState.selectedClipTagId = clipTags.first?.id ?? UUID()
    }
  }

  private var addButton: some View {
    Button(action: {
      self.isAddingMode = true
      self.currentClipTagForEditView = nil
      self.showClipTagModalView = true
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
