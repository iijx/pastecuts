import AppKit
import SwiftUI

struct MainView: View {
  @ObservedObject private var clipViewModel = ClipViewModel.shared
  @ObservedObject private var clipTagViewModel = ClipTagViewModel.shared
  @ObservedObject private var clipTypeViewModel = ClipTypeViewModel.shared
  @State private var activeIndex: Int = 0
  @Binding var searchText: String

  // 过滤后的剪贴板项目
  private var filteredItems: [ClipItem] {
    clipViewModel.filteredItems(byTag: clipTagViewModel.selectedTagId, searchText: searchText)
  }

  var body: some View {
    ZStack {
      if filteredItems.isEmpty {
        emptyStateView
      } else {
        ScrollView(.horizontal, showsIndicators: false) {
          HStack(spacing: 0) {
            ForEach(Array(filteredItems.enumerated()), id: \.element.id) { index, item in
              ClipItemView(
                item: item,
                isActive: activeIndex == index,
                onSelect: {
                  self.activeIndex = index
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
                  clipViewModel.removeItem(withId: item.id)
                }
              )
            }
          }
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
