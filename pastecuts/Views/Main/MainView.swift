import AppKit
import SwiftUI
import SwiftData

struct MainView: View {
  @State private var activeIndex: Int = 0

  // @Query(sort: \ClipItem.createdAt, order: .reverse, animation: .default) var clipItems: [ClipItem]

  @State private var clipViewModel = ClipViewModel.shared
  @State private var appState = AppState.shared

  private var hasClipItems: Bool {
    let a = clipViewModel.filteredClipItems.count > 0
    print("hasClipItems: \(a)")
    return a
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
                  Task {
                    await clipViewModel.removeItem(withId: item.id)
                  }
                }
              )
            }
          }
        }
        .onChange(of: clipViewModel.filteredClipItems) { oldValue, newValue in
            print("MainView: clipItems changed. Old count: \(oldValue.count), New count: \(newValue.count)")
            if newValue.count > oldValue.count {
                print("MainView: New item(s) detected by @Query. Newest item ID: \(newValue.last?.id.uuidString ?? "N/A")")
            } else if newValue.count < oldValue.count {
                print("MainView: Item(s) removed/filtered by @Query.")
            } else {
                print("MainView: clipItems modified by @Query, but count remains the same.")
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
