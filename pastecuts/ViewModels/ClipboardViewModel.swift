//
//  ClipboardViewModel.swift
//  pastecuts
//
//  Created by huan li on 2025/1/30.
//

import Foundation
import Combine
import SwiftUI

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
}