import AppKit
import SwiftUI
import SwiftData

struct MainView: View {
  private var clipViewModel = ClipViewModel.shared
  private var appState = AppState.shared
  private var hasClipItems: Bool {
    return clipViewModel.filteredClipItems.count > 0
  }

  var body: some View {
    ZStack {
      if !hasClipItems {
        emptyStateView
      } else {
        ScrollView(.horizontal, showsIndicators: false) {
          LazyHStack(spacing: 4) {
            ForEach(clipViewModel.filteredClipItems, id:\.id) { item in
              ClipItemView(
                item: item,
                isActive: clipViewModel.activeId == item.id,
                onSelect: {
                  clipViewModel.activeId = item.id
                },
                onCopy: {
                  clipViewModel.copyItemToClip(item)
                },
                onPaste: {
                  clipViewModel.pasteItem(item)
                },
                onCopyAsPlainText: {
                  clipViewModel.copyItemAsPlainText(item)
                },
                onDelete: {
                  Task {
                    await clipViewModel.removeItem(withId: item.id)
                  }
                },
              )
              // .scaleEffect(clipViewModel.newlyAddedItemId == item.id ? 1.02 : 1.0)
              // .opacity(clipViewModel.newlyAddedItemId == item.id ? 0.8 : 1.0)
              // .animation(.spring(response: 0.6, dampingFraction: 0.8, blendDuration: 0), value: clipViewModel.newlyAddedItemId)
              // .transition(.asymmetric(
              //   insertion: .scale(scale: 0.8).combined(with: .opacity),
              //   removal: .scale(scale: 0.8).combined(with: .opacity)
              // ))
            }
          }
          .animation(.spring(response: 0.5, dampingFraction: 0.7), value: clipViewModel.filteredClipItems.count)
          .padding(.trailing, 18)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
      }
    }
  }
  // MARK: - Subviews
  private var emptyStateView: some View {
    VStack(spacing: 12) {
      Image(systemName: "clipboard")
        .font(.system(size: 44, weight: .light))
        .symbolRenderingMode(.hierarchical)
        .foregroundColor(Color.gray.opacity(0.5))
      Text("暂无剪贴板记录")
        .font(.system(size: 19, weight: .semibold))
        .foregroundColor(Color.gray.opacity(0.8))
      Text("复制内容后会自动显示在这里")
        .font(.system(size: 14))
        .foregroundColor(Color.gray.opacity(0.5))
    }
    .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .center)
  }
}
