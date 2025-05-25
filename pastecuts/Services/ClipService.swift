import AppKit
import Foundation
import Combine
import QuickLookUI // 1. 导入 QuickLookUI

class ClipService: NSObject, QLPreviewPanelDataSource, QLPreviewPanelDelegate { // 3. 遵循协议
    static let shared = ClipService()
    private let pasteboard = NSPasteboard.general
    private var lastChangeCount: Int
    private var timer: Timer?

    private let newItemSubject = PassthroughSubject<ClipItem, Never>()
    var newItemPublisher: AnyPublisher<ClipItem, Never> {
        return newItemSubject.eraseToAnyPublisher()
    }

    private var previewItemURL: URL? // 用于存储当前要预览的 URL

    override init() { // 修改为 override init 因为 NSObject 有自己的 init
        self.lastChangeCount = pasteboard.changeCount
        super.init() // 调用父类的 init
    }

    func startMonitoring() {
        print("ClipService startMonitoring")
        stopMonitoring()
        
        // 立即检查一次剪贴板
        checkClipboard()
        
        // 在后台队列和 RunLoop 上创建 Timer
        DispatchQueue.global(qos: .utility).async { [weak self] in
            let timer = Timer(timeInterval: 0.05, repeats: true) { _ in
                self?.checkClipboard()
            }
            self?.timer = timer
            RunLoop.current.add(timer, forMode: .common)
            RunLoop.current.run()
        }
    }

    func stopMonitoring() {
        timer?.invalidate()
        timer = nil
    }

    func quickLookItem(url: URL) {
        self.previewItemURL = url // 4. 准备预览项目

        // 检查共享预览面板是否存在并且可见
        if QLPreviewPanel.sharedPreviewPanelExists(), let existingPanel = QLPreviewPanel.shared(), existingPanel.isVisible {
            existingPanel.reloadData() // 如果面板已存在且可见，则重新加载数据
        } else {
            // 5. 显示和控制预览面板
            // 获取共享预览面板实例
            if let panel = QLPreviewPanel.shared() { // 使用可选绑定来安全地解包
                panel.dataSource = self
                panel.delegate = self // 可选
                panel.makeKeyAndOrderFront(nil) // 显示面板
            } else {
                // 处理 QLPreviewPanel.shared() 返回 nil 的情况，虽然不太可能发生
                print("Error: Could not get shared QLPreviewPanel instance.")
            }
        }
    }

    private func checkClipboard() {
        let currentChangeCount = pasteboard.changeCount
        guard currentChangeCount != lastChangeCount else { return }
        lastChangeCount = currentChangeCount
        // 获取当前活动应用
        let sourceApp = NSWorkspace.shared.frontmostApplication
        let bundleId = sourceApp?.bundleIdentifier
        // 异步解析内容，主线程分发
        DispatchQueue.global(qos: .userInitiated).async { [weak self] in
            guard let self = self else { return }
            if let clipboardItem = self.readFromPasteboard(sourceAppBundleId: bundleId) {
                DispatchQueue.main.async {
                    self.newItemSubject.send(clipboardItem)
                }
            }
        }
    }
    
    private func readFromPasteboard(sourceAppBundleId: String?) -> ClipItem? {
        var clipContents: [ClipContent] = []
      
        // 创建新的 ClipItem
        let newItem = ClipItem(id: UUID(), createdAt: Date(), sourceAppBundleIdentifier: sourceAppBundleId)
      
        // 检查是否有文件路径
        if let fileURLs = pasteboard.readObjects(forClasses: [NSURL.self]) as? [URL], !fileURLs.isEmpty {
          for url in fileURLs {
            if url.isFileURL {
              // 使用工厂方法创建文件内容
              let fileContent = ClipContent.createFileContent(fileURL: url)
              clipContents.append(fileContent)
              newItem.addContent(fileContent)
            }
          }
        }
      
        // 检查是否有图片
        // 注意：这里不使用 else if，以便在有文件路径的同时也能检查图片
        if let images = pasteboard.readObjects(forClasses: [NSImage.self]) as? [NSImage], !images.isEmpty,
           let tiffData = images.first?.tiffRepresentation {
          // 使用工厂方法创建图片内容
          let imageContent = ClipContent.createImageContent(imageData: tiffData)
          clipContents.append(imageContent)
          newItem.addContent(imageContent)
        }
      
        // 检查是否有文本
        // 注意：这里不使用 else if，以便在有文件或图片的同时也能检查文本
        if let string = pasteboard.string(forType: .string), !string.isEmpty {
          // 使用工厂方法创建文本内容
          let textContent = ClipContent.createTextContent(text: string)
          clipContents.append(textContent)
          newItem.addContent(textContent)
        }
      
        // 如果没有内容，返回nil
        if clipContents.isEmpty {
          return nil
        }
      
        return newItem
    }
    
    // MARK: - QLPreviewPanelDataSource
    func numberOfPreviewItems(in panel: QLPreviewPanel!) -> Int {
        return previewItemURL == nil ? 0 : 1
    }
    
    func previewPanel(_ panel: QLPreviewPanel!, previewItemAt index: Int) -> QLPreviewItem! {
        guard let url = previewItemURL else {
            // 理论上不应该发生，因为 numberOfPreviewItems 会返回 0
            // 但作为安全措施，返回一个有效的占位符或处理错误
            return NSURL(string: "file:///")! // 返回一个临时的空 URL，避免崩溃
        }
        return url as QLPreviewItem
    }
    
    // MARK: - QLPreviewPanelDelegate (可选)
    // func previewPanelWillClose(_ panel: QLPreviewPanel!) {
    //     print("Preview panel will close")
    // }
}