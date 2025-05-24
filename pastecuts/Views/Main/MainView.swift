import AppKit
import SwiftUI

struct MainView: View {
  @ObservedObject private var clipboardViewModel = ClipboardViewModel.shared
  @ObservedObject private var tagViewModel = TagViewModel.shared
  @State private var activeIndex: Int = 0
  @Binding var searchText: String

  // 过滤后的剪贴板项目
  private var filteredItems: [ClipboardItem] {
    clipboardViewModel.filteredItems(byTag: tagViewModel.selectedTagId, searchText: searchText)
  }

  var body: some View {
    ZStack {
      if filteredItems.isEmpty {
        emptyStateView
      } else {
        ScrollView(.horizontal, showsIndicators: false) {
          HStack(spacing: 0) {
            ForEach(Array(filteredItems.enumerated()), id: \.element.id) { index, item in
              ClipboardItemView(
                item: item,
                isActive: activeIndex == index,
                onSelect: {
                  self.activeIndex = index
                },
                onCopy: {
                  clipboardViewModel.copyItemToClipboard(item)
                },
                onPaste: {
                  clipboardViewModel.pasteItem(item)
                },
                onPasteAsPlainText: {
                  clipboardViewModel.pasteItemAsPlainText(item)
                },
                onDelete: {
                  clipboardViewModel.removeItem(withId: item.id)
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
