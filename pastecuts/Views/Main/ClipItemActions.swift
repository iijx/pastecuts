import AppKit
import SwiftUI

// 剪贴板项目操作工具类
struct ClipItemActions {
  // MARK: - Context Menu Helper Functions
  
  static func copyPath(for urls: [URL]) {
    let paths = urls.map { $0.path }.joined(separator: "\n")
    NSPasteboard.general.clearContents()
    NSPasteboard.general.setString(paths, forType: .string)
    ToastManager.shared.showToast(message: "路径已复制")
  }
  
  static func revealInFinder(_ urls: [URL]) {
    NSWorkspace.shared.activateFileViewerSelecting(urls)
  }
  
  @MainActor static func quickLookItem(_ url: URL) {
    // 为了使用 QLPreviewPanel，我们需要一个 PanelController
    // 这通常在 AppKit 应用中更容易管理。在 SwiftUI 中，可能需要一些桥接。
    ClipService.shared.quickLookItem(url: url)
    print("Quick Look: \(url.path)")
    ToastManager.shared.showToast(message: "正在准备快速预览...")
  }
  
  // 获取文件URL列表
  static func getFileURLs(from item: ClipItem) -> [URL] {
    return item.contents?.compactMap { content -> URL? in
      if content.type == .file, let url = content.filePath { return URL(fileURLWithPath: url) }
      return nil
    } ?? []
  }
  
  // 获取图片文件URL列表
  static func getImageFileURLs(from item: ClipItem) -> [URL] {
    return item.contents?.compactMap { content -> URL? in
      if content.type == .image, let url = content.filePath {
        return URL(fileURLWithPath: url) 
      }
      return nil
    } ?? []
  }
}
