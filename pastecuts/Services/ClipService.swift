import AppKit
import Combine
import Foundation
import OSLog
import QuickLookUI

@Observable
class ClipService: NSObject, QLPreviewPanelDataSource {
  static let shared = ClipService()

  // MARK: - Properties
  private let pasteboard = NSPasteboard.general
  private var lastChangeCount: Int
  private var monitoringTask: Task<Void, Never>?
  /// 记录本应用自己写入剪贴板后的 changeCount，用于忽略自我触发
  private var lastSelfChangeCount: Int = -1
  
  private let newItemSubject = PassthroughSubject<ClipItem, Never>()
  var newItemPublisher: AnyPublisher<ClipItem, Never> {
    return newItemSubject.eraseToAnyPublisher()
  }

  private var previewItemURL: URL?

  private let logger = Logger(subsystem: "com.pastecuts.app", category: "ClipService")

  // MARK: - Constants
  private static let monitoringInterval: Duration = .milliseconds(600)

  // MARK: - Initialization
  private override init() {
    lastChangeCount = pasteboard.changeCount
    super.init()
  }

  deinit {
    Task { @MainActor [weak self] in 
      self?.stopMonitoring()
    }
  }

  // MARK: - Monitoring
  func startMonitoring() {
    logger.info("ClipService startMonitoring")
    stopMonitoring()

    lastChangeCount = pasteboard.changeCount

    // 使用 Swift 6 的结构化并发
    monitoringTask = Task.detached(priority: .utility) { [weak self] in
      while !Task.isCancelled {
        await self?.checkClipboard()
        try? await Task.sleep(for: Self.monitoringInterval)
      }
    }
  }

  func stopMonitoring() {
    monitoringTask?.cancel()
    monitoringTask = nil
  }

  // MARK: - Quick Look
  func quickLookItem(url: URL) {
    Task { @MainActor in
      previewItemURL = url

      guard let panel = QLPreviewPanel.shared() else {
        logger.error("Could not get shared QLPreviewPanel instance")
        return
      }

      panel.dataSource = self
      panel.delegate = self

      if QLPreviewPanel.sharedPreviewPanelExists() && panel.isVisible {
        panel.reloadData()
      } else {
        panel.makeKeyAndOrderFront(nil)
      }
    }
  }

  // MARK: - Private Methods
  private func checkClipboard() async {
    let currentChangeCount = pasteboard.changeCount
    guard currentChangeCount != lastChangeCount else { return }

    await MainActor.run {
      self.lastChangeCount = currentChangeCount
    }

    // 如果是本应用自己写入的剪贴板变化，直接忽略
    if currentChangeCount == lastSelfChangeCount {
      return
    }

    // 获取当前活动应用
    let sourceApp = await MainActor.run {
      NSWorkspace.shared.frontmostApplication
    }
    let bundleId = sourceApp?.bundleIdentifier

    // 如果来源是本应用，直接忽略（作为二级保护）
    if bundleId == "com.iijx.pastecuts" {
      return
    }

    // 异步解析内容
    if let clipboardItem = await readFromPasteboard(sourceAppBundleId: bundleId) {
      self.newItemSubject.send(clipboardItem)
    }
  }

  /// 标记当前剪贴板变化为本应用自己产生的，ClipService 将忽略此次变化
  func markSelfChange() {
    lastSelfChangeCount = pasteboard.changeCount
  }

  // MARK: - Content Reading
  private func readFromPasteboard(sourceAppBundleId: String?) async -> ClipItem? {
    let newItem = ClipItem(id: UUID(), sourceAppBundleIdentifier: sourceAppBundleId)
    logger.debug("ClipService has newItem: \(newItem.id)")

    // 串行处理不同类型的内容，避免并发写入 item.contents 导致数据竞争
    let hasRichText = await processRichTextContent(for: newItem)
    let hasFile = await processFileContent(for: newItem)
    let hasImage = await processImageContent(for: newItem)
    let hasText = await processTextContent(for: newItem)

    let hasContent = hasRichText || hasFile || hasImage || hasText

    guard hasContent else {
      return nil
    }

    // 补充搜索索引：如果没有文本内容但有文件/图片，用文件名等信息作为搜索片段
    if newItem.searchableTextSnippetLowercased == nil {
      var snippets: [String] = []
      if let contents = newItem.contents {
        for content in contents {
          if content.type == .file, let path = content.filePath {
            snippets.append(URL(fileURLWithPath: path).lastPathComponent)
          } else if content.type == .image {
            snippets.append("图片 image")
          }
        }
      }
      if !snippets.isEmpty {
        newItem.searchableTextSnippetLowercased = snippets.joined(separator: " ").lowercased()
      }
    }

    // 设置显示类型
    newItem.displayType = ClipDisplayType.determineType(from: newItem)
    logger.debug("ClipService add displayType: \(String(describing: newItem.displayType))")

    return newItem
  }

  // MARK: - Content Processing Methods
  private func processRichTextContent(for item: ClipItem) async -> Bool {
    let richTypes: [(format: RichTextFormat, pbType: NSPasteboard.PasteboardType, isString: Bool)] = [
      (.html, .html, true),
      (.rtf, .rtf, false),
      (.rtfd, NSPasteboard.PasteboardType("com.apple.rtfd"), false),
      (.webArchive, NSPasteboard.PasteboardType("com.apple.webarchive"), false),
      (.attributed, .rtf, false),
    ]

    var hasRichContent = false

    for (format, pbType, isString) in richTypes {
      let content: ClipContent?

      if isString {
        if let str = await MainActor.run(body: { pasteboard.string(forType: pbType) }),
           !str.isEmpty
        {
          logger.debug("ClipService has rich text html: \(pbType.rawValue)")
          content = ClipContent.createRichContent(str, richTextFormat: format)
        } else {
          content = nil
        }
      } else {
        if let data = await MainActor.run(body: { pasteboard.data(forType: pbType) }),
           !data.isEmpty
        {
          logger.debug("ClipService has rich text data: \(pbType.rawValue)")
          content = ClipContent.createRichContent(data, richTextFormat: format)
        } else {
          content = nil
        }
      }

      if let content = content {
        item.addContent(content)
        hasRichContent = true
      }
    }

    return hasRichContent
  }

  private func processFileContent(for item: ClipItem) async -> Bool {
    guard let fileURLs = await MainActor.run(body: {
      pasteboard.readObjects(forClasses: [NSURL.self]) as? [URL]
    }), !fileURLs.isEmpty else {
      return false
    }

    let validFileURLs = fileURLs.filter { $0.isFileURL }
    guard !validFileURLs.isEmpty else {
      return false
    }

    for url in validFileURLs {
      logger.debug("ClipService has file: \(url.path)")
      let fileContent = ClipContent.createFileContent(fileURL: url, checkIsNeedCache: validFileURLs.count == 1)
      item.addContent(fileContent)
    }

    return true
  }

  private func processImageContent(for item: ClipItem) async -> Bool {
    guard let tiffData = await MainActor.run(body: { () -> Data? in
      guard let images = pasteboard.readObjects(forClasses: [NSImage.self]) as? [NSImage],
            !images.isEmpty,
            let firstImage = images.first,
            let tiffData = firstImage.tiffRepresentation else {
        return nil
      }
      return tiffData
    }) else {
      return false
    }
    
    logger.debug("ClipService has image")
    let imageContent = ClipContent.createImageContent(imageData: tiffData)
    item.addContent(imageContent)
    
    return true
  }

  private func processTextContent(for item: ClipItem) async -> Bool {
    guard let string = await MainActor.run(body: {
      pasteboard.string(forType: .string)
    }), !string.isEmpty else {
      return false
    }

    logger.debug("ClipService has text: \(string.prefix(50))...")
    let textContent = ClipContent.createTextContent(text: string)
    item.searchableTextSnippetLowercased = string.lowercased()
    item.addContent(textContent)

    return true
  }
}

// MARK: - QLPreviewPanelDataSource

extension ClipService {
  func numberOfPreviewItems(in _: QLPreviewPanel!) -> Int {
    return previewItemURL == nil ? 0 : 1
  }

  func previewPanel(_: QLPreviewPanel!, previewItemAt _: Int) -> QLPreviewItem! {
    guard let url = previewItemURL else {
      return NSURL(string: "file:///")!
    }
    return url as QLPreviewItem
  }
}

// MARK: - QLPreviewPanelDelegate

extension ClipService {
  // Swift 6 中可以添加更多的代理方法
  func previewPanelWillClose(_: QLPreviewPanel!) {
    Task { @MainActor in
      logger.info("Preview panel will close")
    }
  }
}

// MARK: - Sendable Conformance

extension ClipService {
  // 确保线程安全的访问方法
  func getNewItemPublisher() -> AnyPublisher<ClipItem, Never> {
    return newItemPublisher
  }
}
