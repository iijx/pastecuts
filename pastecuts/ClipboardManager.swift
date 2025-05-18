import AppKit
import SwiftUI

class ClipboardManager: ObservableObject {
  @Published var items: [ClipboardItem] = []

  private let pasteboard = NSPasteboard.general
  private var changeCount: Int
  private var timer: Timer?

  init() {
    print("ClipboardManager init")
    changeCount = pasteboard.changeCount
    loadLocalClipboardItems() // 优先加载本地数据
    startListening()
    DispatchQueue.global(qos: .background).async {
      // self.loadClipboardItemsFromiCloud() // 异步加载 iCloud 数据
    }
  }

  // 每隔 0.3s 检查一次剪贴板变化
  func startListening() {
    timer = Timer.scheduledTimer(withTimeInterval: 0.3, repeats: true) { [weak self] _ in
      self?.checkClipboard()
    }
  }

  func checkClipboard() {
    guard pasteboard.changeCount != changeCount else { return }
    changeCount = pasteboard.changeCount
  
    // 判断剪贴板内容是否来自当前应用：检查自定义标记类型
    if pasteboard.types?.contains(.customType) == true {
      print("来自本应用的剪贴板设置，忽略")
      return
    }
  
    let frontApp = NSWorkspace.shared.frontmostApplication
    let sourceName = frontApp?.localizedName ?? ""
    let defaultIconPath = "/System/Library/CoreServices/CoreTypes.bundle/Contents/Resources/GenericApplicationIcon.icns"
    let sourceIcon = frontApp?.icon ?? NSWorkspace.shared.icon(forFile: defaultIconPath) // 使用默认图标
  
    var contents: [ClipboardContent] = []
    if let pasteItems = pasteboard.pasteboardItems {
      for item in pasteItems {
        print("Available types: \(item.types)")
  
        // 检查文件 URL
        if let fileURLString = item.string(forType: .fileURL), let url = URL(string: fileURLString) {
          print("123 url")
          contents.append(.file(url))
        }
        // 检查图片
        else if let data = item.data(forType: .png), let image = NSImage(data: data) {
          print("123 tiff image")
          contents.append(.image(image))
        }
        // 检查图片（这里采用 TIFF 数据）
        else if let data = item.data(forType: .tiff), let image = NSImage(data: data) {
          print("123 tiff image")
          contents.append(.image(image))
        }
        // 检查文本内容
        else if let text = item.string(forType: .string) {
          print("123 text")
          contents.append(.text(text))
        }
      }
    }
    let newItems = ClipboardItem(contents: contents, sourceAppName: sourceName, sourceAppIcon: sourceIcon)
    DispatchQueue.main.async {
      self.items.insert(newItems, at: 0)
      // 延迟保存，避免频繁写入
      DispatchQueue.global(qos: .background).asyncAfter(deadline: .now() + 5) {
        self.saveClipboardItemsToiCloud()
      }
    }
  }

  func saveClipboardItemsToiCloud() {
    // 使用 iCloud Documents 存储数据
    let fileManager = FileManager.default
    guard let iCloudURL = fileManager.url(forUbiquityContainerIdentifier: nil)?.appendingPathComponent("Documents") else {
      print("iCloud 不可用")
      return
    }

    let fileURL = iCloudURL.appendingPathComponent("clipboardItems.json")
    do {
      let itemsData = try JSONEncoder().encode(items)
      try itemsData.write(to: fileURL)
      saveLocalClipboardItems() // 同时保存到本地
      print("保存到 iCloud OK 了吧")
    } catch {
      print("保存到 iCloud 失败: \(error)")
    }
  }

  func loadClipboardItemsFromiCloud() {
    // 从 iCloud Documents 加载数据
    let startLoadTime = Date()
    print("开始加载icloud 数据 \(startLoadTime)")
    let fileManager = FileManager.default
    guard let iCloudURL = fileManager.url(forUbiquityContainerIdentifier: nil)?.appendingPathComponent("Documents") else {
      print("iCloud 不可用")
      return
    }

    let fileURL = iCloudURL.appendingPathComponent("clipboardItems.json")
    do {
      let itemsData = try Data(contentsOf: fileURL)
      let iCloudItems = try JSONDecoder().decode([ClipboardItem].self, from: itemsData)
      DispatchQueue.main.async {
        self.items = iCloudItems // 更新 items
      }
      print("从 iCloud 加载成功！\(Date().timeIntervalSince(startLoadTime))")
    } catch {
      print("从 iCloud 加载失败: \(error)")
    }
  }

  private func saveLocalClipboardItems() {
    // 保存数据到本地
    let fileManager = FileManager.default
    let localURL = fileManager.urls(for: .documentDirectory, in: .userDomainMask).first!
    let fileURL = localURL.appendingPathComponent("localClipboardItems.json")
    do {
      let itemsData = try JSONEncoder().encode(items)
      try itemsData.write(to: fileURL)
      print("保存到本地成功")
    } catch {
      print("保存到本地失败: \(error)")
    }
  }

  private func loadLocalClipboardItems() {
    // 从本地加载数据
    let fileManager = FileManager.default
    let localURL = fileManager.urls(for: .documentDirectory, in: .userDomainMask).first!
    let fileURL = localURL.appendingPathComponent("localClipboardItems.json")
    do {
      let itemsData = try Data(contentsOf: fileURL)
      items = try JSONDecoder().decode([ClipboardItem].self, from: itemsData)
      print("从本地加载成功")
    } catch {
      print("从本地加载失败: \(error)")
    }
  }

  deinit {
    timer?.invalidate()
  }
}
