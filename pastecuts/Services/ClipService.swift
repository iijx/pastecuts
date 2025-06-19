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
  
  // 添加忽略标志
  private var shouldIgnoreNextChange = false
  private var ignoreChangeCount: Int = 0

  private let newItemSubject = PassthroughSubject<ClipItem, Never>()
  var newItemPublisher: AnyPublisher<ClipItem, Never> {
    return newItemSubject.eraseToAnyPublisher()
  }

  private var previewItemURL: URL?

  private let logger = Logger(subsystem: "com.pastecuts.app", category: "ClipService")

  // MARK: - Constants
  private static let monitoringInterval: Duration = .milliseconds(50)

  // MARK: - Initialization
  override init() {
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

  // 添加方法来设置忽略标志
  func setIgnoreNextChange() {
    shouldIgnoreNextChange = true
    ignoreChangeCount = pasteboard.changeCount + 1
  }

  private func checkClipboard() async {
    let currentChangeCount = pasteboard.changeCount
    guard currentChangeCount != lastChangeCount else { return }

    // 检查是否应该忽略这次变化
    print("shouldIgnoreNextChange: \(shouldIgnoreNextChange)", currentChangeCount, ignoreChangeCount)
    if shouldIgnoreNextChange && currentChangeCount == ignoreChangeCount {
      await MainActor.run {
        self.lastChangeCount = currentChangeCount
        self.shouldIgnoreNextChange = false
      }
      return
    }

    await MainActor.run {
      self.lastChangeCount = currentChangeCount
    }

    // 获取当前活动应用
    let sourceApp = await MainActor.run {
      NSWorkspace.shared.frontmostApplication
    }
    let bundleId = sourceApp?.bundleIdentifier

    // 异步解析内容
    if let clipboardItem = await readFromPasteboard(sourceAppBundleId: bundleId) {
      self.newItemSubject.send(clipboardItem)
    }
  }

  // MARK: - Content Reading
  private func readFromPasteboard(sourceAppBundleId: String?) async -> ClipItem? {
    let newItem = ClipItem(id: UUID(), sourceAppBundleIdentifier: sourceAppBundleId)
    logger.debug("ClipService has newItem: \(newItem.id)")

    // 使用 async let 并行处理不同类型的内容
    async let fileResult = processFileContent(for: newItem)
    async let imageResult = processImageContent(for: newItem)
    async let textResult = processTextContent(for: newItem)
    async let richTextResult = processRichTextContent(for: newItem)

    let results = await [richTextResult, fileResult, imageResult, textResult]
    let hasContent = results.contains(true)

    guard hasContent else {
      return nil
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
