//
//  ClipboardViewModel.swift
//  pastecuts
//
//  Created by huan li on 2025/1/30.
//

import Foundation
import Combine
import SwiftUI
import AppKit // For NSPasteboard, NSImage, CGEvent related functionalities

class ClipboardViewModel: ObservableObject {
  static let shared = ClipboardViewModel()
  
  private let clipboardService: ClipboardService
  private let storageService: StorageService
  private var cancellables = Set<AnyCancellable>()
  
  @Published var items: [ClipboardItem] = []
  @Published var isMonitoring: Bool = false
  
  private init() {
    self.clipboardService = ClipboardService()
    self.storageService = StorageService()
    
    // 从存储加载数据
    loadItems()
    
    // 监听剪贴板服务的新项目
    clipboardService.newItemPublisher
      .receive(on: DispatchQueue.main)
      .sink { [weak self] newItem in
        self?.addItem(newItem)
      }
      .store(in: &cancellables)
  }
  
  func startMonitoring() {
    guard !isMonitoring else { return }
    clipboardService.startMonitoring()
    isMonitoring = true
  }
  
  func stopMonitoring() {
    guard isMonitoring else { return }
    clipboardService.stopMonitoring()
    isMonitoring = false
  }
  
  func addItem(_ item: ClipboardItem) {
    // 检查是否已存在相同内容的项目
    if !items.contains(where: { self.isSameContent($0, item) }) {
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
      if !item.tagIds.contains(tagId) {
        item.tagIds.append(tagId)
        items[index] = item
        saveItems()
      }
    }
  }
  
  func filteredItems(byTag tagId: UUID?, searchText: String) -> [ClipboardItem] {
    var filtered = items
    
    // 按标签过滤
    if let tagId = tagId, tagId != TagViewModel.shared.allItemsTag.id {
      filtered = filtered.filter { $0.tagIds.contains(tagId) }
    }
    
    // 按搜索文本过滤
    if !searchText.isEmpty {
      filtered = filtered.filter { item in
        for content in item.contents {
          switch content {
          case .text(let text):
            if text.localizedCaseInsensitiveContains(searchText) {
              return true
            }
          case .file(let url):
            if url.lastPathComponent.localizedCaseInsensitiveContains(searchText) {
              return true
            }
          default:
            break
          }
        }
        return false
      }
    }
    
    return filtered
  }

  // MARK: - Clipboard Actions

  func copyItemToClipboard(_ item: ClipboardItem) {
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

  func pasteItem(_ item: ClipboardItem) {
    copyItemToClipboard(item)
    simulatePasteCommand()
    // Optionally, hide the app window after pasting
    // WindowManager.shared.hideWindow()
  }

  func pasteItemAsPlainText(_ item: ClipboardItem) {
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
        copyItemToClipboard(item) // Fallback to normal copy
        simulatePasteCommand()
        ToastManager.shared.showToast(message: "内容非文本，已常规粘贴")
    } else {
        ToastManager.shared.showToast(message: "无内容可粘贴")
    }
  }
  
  // MARK: - Private Methods
  
  private func loadItems() {
    if let loadedItems = storageService.loadClipboardItems() {
      self.items = loadedItems
    }
  }
  
  private func saveItems() {
    storageService.saveClipboardItems(items)
  }
  
  private func isSameContent(_ item1: ClipboardItem, _ item2: ClipboardItem) -> Bool {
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