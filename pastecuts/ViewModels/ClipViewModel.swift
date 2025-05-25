//
//  ClipViewModel.swift
//  pastecuts
//
//  Created by huan li on 2025/5/25.
//

import Foundation
import Combine
import SwiftUI
import AppKit // For NSPasteboard, NSImage, CGEvent related functionalities

class ClipViewModel: ObservableObject {
  static let shared = ClipViewModel()
  
  private let clipService: ClipService
  private let storageService: StorageService
  private var cancellables = Set<AnyCancellable>()
  
  @Published var items: [ClipItem] = []
  @Published var isMonitoring: Bool = false
  
  private init() {
    self.clipService = ClipService()
    self.storageService = StorageService()
    
    // 从存储加载数据
    loadItems()
    
    // 监听剪贴板服务的新项目
    clipService.newItemPublisher
      .receive(on: DispatchQueue.main)
      .sink { [weak self] newItem in
        self?.addItem(newItem)
      }
      .store(in: &cancellables)
  }
  
  func startMonitoring() {
    guard !isMonitoring else { return }
    clipService.startMonitoring()
    isMonitoring = true
  }
  
  func stopMonitoring() {
    guard isMonitoring else { return }
    clipService.stopMonitoring()
    isMonitoring = false
  }
  
  func addItem(_ item: ClipItem) {
    if let index = items.firstIndex(where: { self.isSameContent($0, item) }) {
      // 已存在：移到最前面
      let existingItem = items.remove(at: index)
      items.insert(existingItem, at: 0)
      saveItems()
    } else {
      // 不存在：插入新项
      items.insert(item, at: 0)
      saveItems()
    }
  }
  
  func removeItem(at index: Int) {
    guard index >= 0 && index < items.count else { return }
    items.remove(at: index)
    saveItems()
  }
  
  func removeItem(withId id: UUID) {
    items.removeAll { $0.id == id }
    saveItems()
  }
  
  func moveItem(withId id: UUID, toTag tagId: UUID) {
    if let index = items.firstIndex(where: { $0.id == id }) {
      var item = items[index]
      item.tagId = tagId
      items[index] = item
      saveItems()
    }
  }
  
  func filteredItems(byTag tagId: UUID, searchText: String) -> [ClipItem] {
    // 缓存外部依赖，减少多次访问
    let selectedType = ClipTypeViewModel.shared.selectedClipType
    let tagAllId = TagViewModel.shared.tagAllId
    let isFilterByTag = tagId != tagAllId
    let isFilterByType = selectedType != .all
    let isFilterBySearch = !searchText.isEmpty
    
    if !isFilterByTag && !isFilterByType && !isFilterBySearch {
      return items
    }

    // 极致性能：单次遍历 contents，合并类型和搜索判断
    return items.filter { item in
      // 标签过滤优先，快速短路
      if isFilterByTag && item.tagId != tagId {
        return false
      }
      
      // 如果无需类型和搜索过滤，直接返回 true
      if !isFilterByType && !isFilterBySearch {
        return true
      }
      
      var matchesType = !isFilterByType
      var matchesSearch = !isFilterBySearch
      
      // 只遍历一次 contents
      for content in item.contents {
        // 类型过滤
        if isFilterByType && !matchesType {
          switch (content, selectedType) {
          case (.text(_), .text):
            matchesType = true
          case (.image(_), .image):
            matchesType = true
          case (.file(_), .file):
            matchesType = true
          case (.file(let url), .link):
            if url.absoluteString.hasPrefix("http") || url.absoluteString.hasPrefix("https") { matchesType = true }
          case (.text(let text), .link):
            if text.hasPrefix("http") || text.hasPrefix("https") { matchesType = true }
          case (.text(let text), .color):
            if text.hasPrefix("#") && (text.count == 7 || text.count == 9) { matchesType = true }
          default: break
          }
        }
        // 搜索过滤
        if isFilterBySearch && !matchesSearch {
          switch content {
          case .text(let text):
            if text.localizedCaseInsensitiveContains(searchText) { matchesSearch = true }
          case .file(let url):
            if url.lastPathComponent.localizedCaseInsensitiveContains(searchText) { matchesSearch = true }
          default: break
          }
        }
        // 如果两个都已匹配，无需继续遍历
        if matchesType && matchesSearch { break }
      }
      // 两个条件都需满足
      return matchesType && matchesSearch
    }
  }

  // MARK: - Clipboard Actions

  func copyItemToClip(_ item: ClipItem) {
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
        // For a single file, it's often better to write as a file URL array
        // pasteboard.setString(url.absoluteString, forType: .fileURL) // Deprecated way
        pasteboard.writeObjects([url as NSURL])
      }
    } else {
      // Handle multiple files by writing an array of file URLs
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

    // You might want a custom type to identify that this was copied by your app
    // pasteboard.setString("pastecuts", forType: .customType) // Assuming .customType is defined elsewhere
    ToastManager.shared.showToast(message: "复制成功！")
  }

  func pasteItem(_ item: ClipItem) {
    copyItemToClip(item)
    simulatePasteCommand()
    // Optionally, hide the app window after pasting
    // WindowManager.shared.hideWindow()
  }

  func pasteItemAsPlainText(_ item: ClipItem) {
    if case let .text(text) = item.contents.first { // Assuming first content is primary if multiple
        let pasteboard = NSPasteboard.general
        pasteboard.clearContents()
        pasteboard.setString(text, forType: .string)
        simulatePasteCommand()
        // Optionally, hide the app window after pasting
        // WindowManager.shared.hideWindow()
    } else if item.contents.first != nil {
        // If the first item is not text but exists, perhaps just copy it normally and paste
        // Or show a toast "Cannot paste as plain text"
        copyItemToClip(item) // Fallback to normal copy
        simulatePasteCommand()
        ToastManager.shared.showToast(message: "内容非文本，已常规粘贴")
    } else {
        ToastManager.shared.showToast(message: "无内容可粘贴")
    }
  }
  
  // MARK: - Private Methods
  
  private func loadItems() {
    if let loadedItems = storageService.loadClipItems() {
      self.items = loadedItems
    }
  }
  
  private func saveItems() {
    storageService.saveClipItems(items)
  }
  
  private func isSameContent(_ item1: ClipItem, _ item2: ClipItem) -> Bool {
    guard item1.contents.count == item2.contents.count else { return false }
    
    for i in 0..<item1.contents.count {
      let content1 = item1.contents[i]
      let content2 = item2.contents[i]
      
      switch (content1, content2) {
      case (.text(let text1), .text(let text2)):
        if text1 != text2 { return false }
      case (.image(let data1), .image(let data2)):
        if data1 != data2 { return false }
      case (.file(let url1), .file(let url2)):
        if url1 != url2 { return false }
      default:
        return false
      }
    }
    
    return true
  }

  private func simulatePasteCommand() {
    // Ensure accessibility permissions are granted for this to work reliably.
    // Using new CGEventSource(stateID: .hidSystemState) is recommended for modern macOS
    let source = CGEventSource(stateID: .hidSystemState)

    // Simulate Command-V (keydown)
    if let eventDown = CGEvent(keyboardEventSource: source, virtualKey: 0x09, keyDown: true) { // 0x09 is kVK_ANSI_V
      eventDown.flags = .maskCommand
      eventDown.post(tap: .cghidEventTap)
    }

    // Simulate Command-V (keyup)
    if let eventUp = CGEvent(keyboardEventSource: source, virtualKey: 0x09, keyDown: false) {
      eventUp.flags = .maskCommand
      eventUp.post(tap: .cghidEventTap)
    }
  }
}
