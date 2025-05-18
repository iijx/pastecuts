import AppKit
import SwiftUI

struct MainContentView: View {
  @ObservedObject var clipboardItems = ClipboardManager()
  @State private var activeIndex: Int = 0
  @Binding var searchText: String // 改为 Binding，用于接收搜索文本

  // 添加过滤后的剪贴板项目计算属性
  private var filteredItems: [ClipboardItem] {
    if searchText.isEmpty {
      return clipboardItems.items
    }
    return clipboardItems.items.filter { item in
      // 检查文本内容
      if let textContent = item.contents.first {
        switch textContent {
        case let .text(text):
          return text.localizedCaseInsensitiveContains(searchText)
        case let .file(url):
          return url.lastPathComponent.localizedCaseInsensitiveContains(searchText)
        default:
          return false
        }
      }
      return false
    }
  }

  var body: some View {
    ZStack {
      if filteredItems.isEmpty { // 使用过滤后的数组
        Text("Nothing History")
          .font(.system(size: 32))
          .frame(maxWidth: .infinity, maxHeight: .infinity)
          .foregroundColor(Color.gray)
          .multilineTextAlignment(.center)
          .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .center)
      } else {
        ScrollView(.horizontal, showsIndicators: false) {
          HStack(spacing: 16) {
            ForEach(Array(filteredItems.enumerated()), id: \.element.id) { index, item in
              ClipboardItemView(
                item: item,
                isActive: activeIndex == index,
                action: {
                  self.activeIndex = index
                },
                copy: {
                  setClipboardContent(item: item)
                },
                onPaste: {
                  setClipboardContent(item: item)
                  simulatePasteCommand()
                },
                onPasteAsPlainText: {
                  if case let .text(text) = item.contents[0] {
                    let pasteboard = NSPasteboard.general
                    pasteboard.clearContents()
                    pasteboard.setString(text, forType: .string)
                    simulatePasteCommand()
                  }
                },
                onMove: { _ in
                  // TODO: 实现移动到标签功能
                },
                onDelete: {
                  clipboardItems.items.remove(at: index)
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
      case let .image(image):
        if let tiffData = image.tiffRepresentation {
          pasteboard.setData(tiffData, forType: .tiff)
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
