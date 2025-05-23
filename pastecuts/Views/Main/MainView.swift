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
        Text("Nothing History")
          .font(.system(size: 32))
          .frame(maxWidth: .infinity, maxHeight: .infinity)
          .foregroundColor(Color.gray)
          .multilineTextAlignment(.center)
          .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .center)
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
                  setClipboardContent(item: item)
                },
                onPaste: {
                  setClipboardContent(item: item)
                  simulatePasteCommand()
                },
                onPasteAsPlainText: {
                  if case let .text(text) = item.contents.first {
                    let pasteboard = NSPasteboard.general
                    pasteboard.clearContents()
                    pasteboard.setString(text, forType: .string)
                    simulatePasteCommand()
                  }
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

  private func setClipboardContent(item: ClipboardItem) {
    let pasteboard = NSPasteboard.general
    pasteboard.clearContents()

    if item.contents.count == 1 {
      switch item.contents[0] {
      case let .text(text):
        pasteboard.setString(text, forType: .string)
      case let .image(data):
        if let nsImage = NSImage(data: data) {
          pasteboard.writeObjects([nsImage])
        }
      case let .file(url):
        pasteboard.setString(url.absoluteString, forType: .fileURL)
      }
    } else {
      let fileURLs = item.contents.compactMap { content -> URL? in
        if case let .file(url) = content {
          return url
        }
        return nil
      }
      if !fileURLs.isEmpty {
        pasteboard.writeObjects(fileURLs as [NSPasteboardWriting])
      }
    }

    pasteboard.setString("pastecuts", forType: .customType)
    ToastManager.shared.showToast(message: "复制成功！")
  }

  private func simulatePasteCommand() {
    if let event = CGEvent(keyboardEventSource: nil, virtualKey: 0x09, keyDown: true) { // V key
      event.flags = .maskCommand
      event.post(tap: .cghidEventTap)
    }
    if let event = CGEvent(keyboardEventSource: nil, virtualKey: 0x09, keyDown: false) {
      event.flags = .maskCommand
      event.post(tap: .cghidEventTap)
    }
  }
}
