import AppKit
import SwiftUI
import SwiftData

struct MainView: View {
  // @Query(sort: \ClipItem.createdAt, order: .reverse, animation: .default) var clipItems: [ClipItem]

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
          HStack(spacing: 0) {
            ForEach(Array(clipViewModel.filteredClipItems.enumerated()), id: \.element.id) { index, item in
              ClipItemView(
                item: item,
                isActive: clipViewModel.activeIndex == index,
                onSelect: {
                  clipViewModel.activeIndex = index
                },
                onCopy: {
                  clipViewModel.copyItemToClip(item)
                },
                onPaste: {
                  clipViewModel.pasteItem(item)
                },
                onPasteAsPlainText: {
                  clipViewModel.pasteItemAsPlainText(item)
                },
                onDelete: {
                  Task {
                    await clipViewModel.removeItem(withId: item.id)
                  }
                }
              )
              .scaleEffect(clipViewModel.newlyAddedItemId == item.id ? 1.02 : 1.0)
              .opacity(clipViewModel.newlyAddedItemId == item.id ? 0.8 : 1.0)
              .animation(.spring(response: 0.6, dampingFraction: 0.8, blendDuration: 0), value: clipViewModel.newlyAddedItemId)
              .transition(.asymmetric(
                insertion: .scale(scale: 0.8).combined(with: .opacity),
                removal: .scale(scale: 0.8).combined(with: .opacity)
              ))
            }
          }
          .animation(.spring(response: 0.5, dampingFraction: 0.7), value: clipViewModel.filteredClipItems.count)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
      }
    }
  }

  // MARK: - Subviews

  private var emptyStateView: some View {
    Text("Nothing History")
      .font(.system(size: 32))
      // .fontWeight(.medium)
      .foregroundColor(Color.gray.opacity(0.8))
      .multilineTextAlignment(.center)
      .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .center)
  }
}
