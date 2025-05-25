//
//  ClipViewModel.swift
//  pastecuts
//
//  Created by huan li on 2025/5/25.
//

import Foundation
import Combine
import SwiftUI
import SwiftData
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
    
    // 从 SwiftData 加载数据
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
    // 检查是否已存在相同内容的项目
    if let existingItem = items.first(where: { self.isSameContent($0, item) }) {
      // 如果已存在，更新创建时间并移动到最前面
      existingItem.createdAt = Date()
      
      // 从列表中移除并重新插入到前面（仅为了UI显示排序）
      if let index = items.firstIndex(where: { $0.id == existingItem.id }) {
        items.remove(at: index)
        items.insert(existingItem, at: 0)
      }
      
      // SwiftData 会自动保存变更，因为 ClipItem 是引用类型
    } else {
      // 如果是新项目，则保存到 SwiftData 并添加到列表
      storageService.saveClipItem(item)
      items.insert(item, at: 0)
    }
  }
  
  func removeItem(at index: Int) {
    guard index >= 0 && index < items.count else { return }
    let item = items[index]
    storageService.deleteClipItem(item)
    items.remove(at: index)
  }
  
  func removeItem(withId id: UUID) {
    if let item = items.first(where: { $0.id == id }) {
      storageService.deleteClipItem(item)
      items.removeAll { $0.id == id }
    }
  }
  
  func moveItem(withId id: UUID, toTag clipTag: ClipTag) {
    if let item = items.first(where: { $0.id == id }) {
      // 将项目添加到标签
      item.addTag(clipTag)
      // SwiftData 会自动保存变更
    }
  }
  
  func removeItemFromTag(itemId: UUID, tagId: UUID) {
    if let item = items.first(where: { $0.id == itemId }),
       let clipTag = ClipTagViewModel.shared.getClipTag(byId: tagId) {
      item.removeTag(clipTag)
      // SwiftData 会自动保存变更
    }
  }
  
  
  func filteredItems(byTag clipTagId: UUID, searchText: String) -> [ClipItem] {
    // 缓存外部依赖，减少多次访问
    let selectedType = ClipTypeViewModel.shared.selectedClipType
    let tagAllId = ClipTagViewModel.shared.tagAllId
    let isFilterByTag = clipTagId != tagAllId
    let isFilterByType = selectedType != .all
    let isFilterBySearch = !searchText.isEmpty
    
    if !isFilterByTag && !isFilterByType && !isFilterBySearch {
      return items
    }

    // 极致性能：单次遍历 contents，合并类型和搜索判断
    return items.filter { item in
      // 标签过滤优先，快速短路
      if isFilterByTag {
        // 使用 SwiftData 关系检查项目是否属于标签
        if !item.clipTags.contains(where: { $0.id == clipTagId }) {
          return false
        }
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
          switch content.contentType {
          case .text:
            if selectedType == .text { matchesType = true }
            
            // 检查是否是链接或颜色
            if let textContent = content.getText() {
              if selectedType == .link && (textContent.hasPrefix("http") || textContent.hasPrefix("https")) {
                matchesType = true
              } else if selectedType == .color && textContent.hasPrefix("#") && (textContent.count == 7 || textContent.count == 9) {
                matchesType = true
              }
            }
            
          case .image:
            if selectedType == .image { matchesType = true }
            
          case .file:
            if selectedType == .file { matchesType = true }
            
            // 检查是否是链接
            if let url = content.getFileURL(), selectedType == .link {
              if url.absoluteString.hasPrefix("http") || url.absoluteString.hasPrefix("https") {
                matchesType = true
              }
            }
          }
        }
        
        // 搜索过滤
        if isFilterBySearch && !matchesSearch {
          switch content.contentType {
          case .text:
            if let text = content.getText(), text.localizedCaseInsensitiveContains(searchText) {
              matchesSearch = true
            }
          case .file:
            if let url = content.getFileURL(), url.lastPathComponent.localizedCaseInsensitiveContains(searchText) {
              matchesSearch = true
            }
          default:
            break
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
      let content = item.contents[0]
      switch content.contentType {
      case .text:
        if let text = content.getText() {
          pasteboard.setString(text, forType: .string)
        }
      case .image:
        if let imageData = content.getImageData(), let nsImage = NSImage(data: imageData) {
          pasteboard.writeObjects([nsImage])
        }
      case .file:
        if let url = content.getFileURL() {
          pasteboard.writeObjects([url as NSURL])
        }
      }
    } else if item.contents.count > 1 {
      // 处理多个文件的情况
      let fileURLs = item.contents.compactMap { content -> URL? in
        if content.contentType == .file {
          return content.getFileURL()
        }
        return nil
      }
      
      if !fileURLs.isEmpty {
        pasteboard.writeObjects(fileURLs as [NSPasteboardWriting])
      }
    }

    ToastManager.shared.showToast(message: "复制成功！")
  }

  func pasteItem(_ item: ClipItem) {
    copyItemToClip(item)
    simulatePasteCommand()
    // 可选：粘贴后隐藏应用窗口
    // WindowManager.shared.hideWindow()
  }

  func pasteItemAsPlainText(_ item: ClipItem) {
    if !item.contents.isEmpty && item.contents[0].contentType == .text {
      // 如果第一个内容是文本
      if let text = item.contents[0].getText() {
        let pasteboard = NSPasteboard.general
        pasteboard.clearContents()
        pasteboard.setString(text, forType: .string)
        simulatePasteCommand()
        // 可选：粘贴后隐藏应用窗口
        // WindowManager.shared.hideWindow()
      }
    } else if !item.contents.isEmpty {
      // 如果第一个内容不是文本，但存在内容
      copyItemToClip(item) // 回退到正常复制
      simulatePasteCommand()
      ToastManager.shared.showToast(message: "内容非文本，已常规粘贴")
    } else {
      ToastManager.shared.showToast(message: "无内容可粘贴")
    }
  }
  
  // MARK: - Private Methods
  
  private func loadItems() {
    // 从 SwiftData 加载剪贴板项目
    self.items = storageService.fetchClipItems()
  }
  
  private func isSameContent(_ item1: ClipItem, _ item2: ClipItem) -> Bool {
    guard item1.contents.count == item2.contents.count else { return false }
    
    for i in 0..<item1.contents.count {
      let content1 = item1.contents[i]
      let content2 = item2.contents[i]
      
      // 比较内容类型
      if content1.contentType != content2.contentType {
        return false
      }
      
      // 根据内容类型比较具体内容
      switch content1.contentType {
      case .text:
        let text1 = content1.getText()
        let text2 = content2.getText()
        if text1 != text2 { return false }
        
      case .image:
        // 对于图片，比较文件URL或数据
        if content1.isExternalReference != content2.isExternalReference { return false }
        
        if content1.isExternalReference {
          // 如果是外部引用，比较URL
          if content1.fileURL != content2.fileURL { return false }
        } else {
          // 如果是内部存储，比较数据
          let data1 = content1.getImageData()
          let data2 = content2.getImageData()
          if data1 != data2 { return false }
        }
        
      case .file:
        // 对于文件，比较URL
        if content1.fileURL != content2.fileURL { return false }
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
