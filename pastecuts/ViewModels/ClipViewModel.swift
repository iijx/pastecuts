//
//  ClipViewModel.swift
//  pastecuts
//
//  Created by huan li on 2025/5/25.
//

import AppKit
import CloudKit
import Combine
import Foundation
import Observation
import SwiftData
import SwiftUI

@Observable
@MainActor
class ClipViewModel {
  static let shared = ClipViewModel()

  // MARK: - Properties

  private let clipService: ClipService
  private var cancellables = Set<AnyCancellable>()
  private let appState = AppState.shared

  var activeId: UUID?
  private(set) var filteredClipItems: [ClipItem] = []
  private(set) var isMonitoring: Bool = false

  // 环境中的 ModelContext
  var modelContext: ModelContext?

  // MARK: - Initialization

  private init() {
    clipService = ClipService()
    setupClipboardMonitoring()
    setupStateObservation()
  }

  // MARK: - Setup Methods
  private func setupClipboardMonitoring() {
    clipService.newItemPublisher
      .receive(on: DispatchQueue.main)
      .sink { [weak self] newItem in
        Task { @MainActor in
          await self?.addItem(newItem)
        }
      }
      .store(in: &cancellables)
  }

  private func setupStateObservation() {
    func startObservation() {
      withObservationTracking {
        _ = appState.selectedClipTagId
        _ = appState.selectedClipType
        _ = appState.searchText
      } onChange: {
        Task { @MainActor in
          print("ClipViewModel: State changed")
          await self.applyFilter()
          // 重新设置观察，确保持续监听
          startObservation()
        }
      }
    }
    startObservation()
  }

  // MARK: - ModelContext Management

  func setModelContext(_ context: ModelContext) {
    modelContext = context
  }

  // MARK: - Monitoring Control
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

  // MARK: - Item Management

  // 添加新增项动画状态
  private(set) var newlyAddedItemId: UUID? = nil
  
  private func addItem(_ item: ClipItem) async {
    guard let modelContext = modelContext else {
      print("ClipViewModel: ModelContext is nil")
      return
    }
  
    // 检查是否已存在相同内容
    do {
      let descriptor = FetchDescriptor<ClipItem>(
        sortBy: [SortDescriptor(\ClipItem.createdAt, order: .reverse)]
      )
      let existingItems = try modelContext.fetch(descriptor)
      
      // 检查最近的几个项目是否有重复内容
      let recentItems = Array(existingItems.prefix(10)) // 只检查最近10个项目
      if let existingDuplicateItem = recentItems.first(where: { isSameContent($0, item) }) {
        print("ClipViewModel: Duplicate content detected. Updating existing item and moving to top.")
        existingDuplicateItem.createdAt = Date() // 更新时间戳，使其排在最前面
        try modelContext.save() // 保存更改
        await applyFilter() // 刷新列表
        return
      }
      
      modelContext.insert(item)
      try modelContext.save()
      
      // 设置新增项ID用于动画
      newlyAddedItemId = item.id
      
      await applyFilter()
      print("ClipViewModel: Item added successfully")
      
      // 延迟清除动画状态
      DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) {
        self.newlyAddedItemId = nil
      }
    } catch {
      // 检查是否是 CloudKit 错误，特别是空间不足的错误
      let nsError = error as NSError
      if let ckError = nsError.userInfo[NSUnderlyingErrorKey] as? CKError, 
         ckError.code == .quotaExceeded {
        
        print("iCloud a/c is full. Data saved locally, but not synced.")
        // 在这里，您可以触发一个全局的 Toast 或 Alert，来通知用户
        // 例如： ToastManager.shared.showToast(message: "iCloud 空间已满，数据已本地保存但无法同步", duration: 5)
        
      } else {
        // 对于其他未知错误，仍然打印出来，方便调试
        print("ClipViewModel: Error adding item: \(error)")
      }
    }
  }

  func removeItem(withId id: UUID) async {
    guard let modelContext = modelContext else {
      print("ClipViewModel: ModelContext is nil")
      return
    }

    do {
      let predicate = #Predicate<ClipItem> { item in
        item.id == id
      }
      let descriptor = FetchDescriptor<ClipItem>(predicate: predicate)
      let items = try modelContext.fetch(descriptor)

      if let item = items.first {
        modelContext.delete(item)
        try modelContext.save()
        await applyFilter() // 刷新列表
        print("ClipViewModel: Item removed successfully")
      }
    } catch {
      print("ClipViewModel: Error removing item: \(error)")
    }
  }

  func clearTag(item: ClipItem) async {
    guard let modelContext = modelContext else {
      print("ClipViewModel: ModelContext is nil")
      return
    }

    item.clearTag()
    do {
      try modelContext.save()
      await applyFilter() // 刷新列表
      print("ClipViewModel: Item cleared tag successfully")
    } catch {
      print("ClipViewModel: Error clearing tag: \(error)")
    }
  }

  func setTag(item: ClipItem, toTag clipTag: ClipTag) async {
    guard let modelContext = modelContext else {
      print("ClipViewModel: ModelContext is nil")
      return
    }

    item.setOneTag(clipTag)
    do {
      try modelContext.save()
      await applyFilter() // 刷新列表
      print("ClipViewModel: Item set tag successfully")
    } catch {
      print("ClipViewModel: Error setting tag: \(error)")
    }
  }

  // MARK: - Filtering
  private func applyFilter() async {
    guard let modelContext = modelContext else {
      filteredClipItems = []
      return
    }

    var predicates: [Predicate<ClipItem>] = []

    // 类型过滤
    if case let .displayType(filterTypeValue) = appState.selectedClipType {
      let targetRawValue = filterTypeValue.rawValue
      predicates.append(
        #Predicate<ClipItem> {
          $0.displayTypeRaw != nil && $0.displayTypeRaw == targetRawValue
        })
    }
    // 如果是 .all，不添加类型过滤谓词

    // 搜索过滤
    let searchText = appState.searchText
    if !searchText.isEmpty {
        predicates.append(#Predicate<ClipItem> { item in
          return item.searchableTextSnippetLowercased?.contains(searchText) == true
        })
    }

    // 标签过滤
    let selectedTagId = appState.selectedClipTagId
    if selectedTagId != ClipTag.DefaultTag.id {
      predicates.append(#Predicate<ClipItem> { item in
        item.clipTags?.contains { tag in
          tag.id == selectedTagId
        } ?? false
      })
    }

    // 组合谓词
    let finalPredicate: Predicate<ClipItem>
    if predicates.isEmpty {
      finalPredicate = #Predicate<ClipItem> { _ in true }
    } else {
      finalPredicate = predicates.reduce(predicates[0]) { result, predicate in
        #Predicate<ClipItem> { item in
          result.evaluate(item) && predicate.evaluate(item)
        }
      }
    }

    let descriptor = FetchDescriptor<ClipItem>(
      predicate: finalPredicate,
      sortBy: [SortDescriptor(\ClipItem.createdAt, order: .reverse)]
    )

    do {
      let newItems = try modelContext.fetch(descriptor)
      
      // 关键：只有当内容真正不同时才更新
      let newItemIds = newItems.map { $0.id }
      let currentItemIds = filteredClipItems.map { $0.id }
      
      if newItemIds != currentItemIds {
        filteredClipItems = newItems
        print("ClipViewModel: Items actually changed, updating UI")
      } else {
        print("ClipViewModel: Items unchanged, skipping UI update")
      }
    } catch {
      print("ClipViewModel: Error fetching filtered items: \(error)")
      filteredClipItems = []
    }
  }

  // MARK: - Clipboard Actions
  func copyItemToClip(_ item: ClipItem) {
    guard let contents = item.contents, !contents.isEmpty else {
      ToastManager.shared.showToast(message: "无内容可复制")
      return
    }
    
    let pasteboard = NSPasteboard.general
    pasteboard.clearContents()

    if contents.count == 1 {
      copySignleContent(contents[0], to: pasteboard)
    } else {
      copyMultipleContents(contents, to: pasteboard)
    }

    // 将该项移动到最前面
    moveItemToFront(item)
    
    ToastManager.shared.showToast(message: "复制成功！")
  }
  
  // 添加移动到最前面的方法
  private func moveItemToFront(_ item: ClipItem) {
    guard let modelContext = modelContext else {
      print("ClipViewModel: ModelContext is nil")
      return
    }
    
    do {
      // 更新项目的创建时间为当前时间，这样它就会排在最前面
      item.createdAt = Date()
      try modelContext.save()
      
      // 重新应用过滤器以更新显示
      Task {
        await applyFilter()
      }
      activeId = item.id;
      print("ClipViewModel: Item moved to front successfully")
    } catch {
      print("ClipViewModel: Error moving item to front: \(error)")
    }
  }

  private func copySignleContent(_ content: ClipContent, to pasteboard: NSPasteboard) {
    switch content.type {
    case .text, .link, .color:
      if let text = content.getText() {
        pasteboard.setString(text, forType: .string)
      }
    case .image:
      if let imageData = content.getImageData(),
         let nsImage = NSImage(data: imageData)
      {
        pasteboard.writeObjects([nsImage])
      }
    case .file:
      if let url = content.getFileURL() {
        pasteboard.writeObjects([url as NSURL])
      }
    case .richText:
      if let richText = content.getText() {
        pasteboard.setString(richText, forType: .string)
      }
    }
  }

  private func copyMultipleContents(_ contents: [ClipContent], to pasteboard: NSPasteboard) {
    // 收集不同类型的内容
    let fileURLs = contents.compactMap { content -> URL? in
      content.type == .file ? content.getFileURL() : nil
    }
    
    let images = contents.compactMap { content -> NSImage? in
      guard content.type == .image, let imageData = content.getImageData() else { return nil }
      return NSImage(data: imageData)
    }
    
    let texts = contents.compactMap { content -> String? in
      switch content.type {
      case .text, .link, .color, .richText:
        return content.getText()
      default:
        return nil
      }
    }
    
    // 按优先级写入剪贴板
    var hasWritten = false
    
    // 1. 优先处理文件
    if !fileURLs.isEmpty {
      pasteboard.writeObjects(fileURLs as [NSPasteboardWriting])
      hasWritten = true
    }
    
    // 2. 处理图片
    if !images.isEmpty && !hasWritten {
      pasteboard.writeObjects(images)
      hasWritten = true
    }
    
    // 3. 处理文本（合并多个文本）
    if !texts.isEmpty && !hasWritten {
      let combinedText = texts.joined(separator: "\n")
      pasteboard.setString(combinedText, forType: .string)
      hasWritten = true
    }
    
    // 4. 如果有混合内容且前面都没有处理，则处理文本部分
    if !hasWritten && !texts.isEmpty {
      let combinedText = texts.joined(separator: "\n")
      pasteboard.setString(combinedText, forType: .string)
    }
  }

  func pasteItem(_ item: ClipItem) {
    copyItemToClip(item)
    simulatePasteCommand()
  }

  func copyItemAsPlainText(_ item: ClipItem) {
    guard let contents = item.contents, !contents.isEmpty else {
      ToastManager.shared.showToast(message: "无内容可复制")
      return
    }

    let pasteboard = NSPasteboard.general
    pasteboard.clearContents()

    // 提取纯文本内容
    var plainTextContent = ""
    for content in contents {
      if let text = content.getText() {
        if !plainTextContent.isEmpty {
          plainTextContent += "\n"
        }
        plainTextContent += text
      }
    }

    if !plainTextContent.isEmpty {
      pasteboard.setString(plainTextContent, forType: .string)
      ToastManager.shared.showToast(message: "已复制为纯文本")
    } else {
      ToastManager.shared.showToast(message: "无文本内容可复制")
    }
  }

  // MARK: - Helper Methods
  private func isSameContent(_ item1: ClipItem, _ item2: ClipItem) -> Bool {
    guard let contents1 = item1.contents,
          let contents2 = item2.contents,
          contents1.count == contents2.count
    else {
      return false
    }

    return zip(contents1, contents2).allSatisfy { content1, content2 in
      areContentsEqual(content1, content2)
    }
  }

  private func areContentsEqual(_ content1: ClipContent, _ content2: ClipContent) -> Bool {
    guard content1.type == content2.type else { return false }

    switch content1.type {
    case .text, .richText, .link, .color:
      return content1.getText() == content2.getText()
    case .image:
      return content1.getImageData() == content2.getImageData()
    case .file:
      return content1.filePath == content2.filePath
    }
  }

  private func simulatePasteCommand() {
    let source = CGEventSource(stateID: .hidSystemState)

    // Command-V keydown
    if let eventDown = CGEvent(keyboardEventSource: source, virtualKey: 0x09, keyDown: true) {
      eventDown.flags = .maskCommand
      eventDown.post(tap: .cghidEventTap)
    }

    // Command-V keyup
    if let eventUp = CGEvent(keyboardEventSource: source, virtualKey: 0x09, keyDown: false) {
      eventUp.flags = .maskCommand
      eventUp.post(tap: .cghidEventTap)
    }
  }

  // 在ClipViewModel类中添加公开的清空方法
  func clearAllItems() async {
    guard let modelContext = modelContext else {
      print("ClipViewModel: ModelContext is nil")
      return
    }
  
    // 添加调试信息
    print("ClipViewModel: Before clearing - filteredClipItems.count = \(filteredClipItems.count)")
    
    do {
      let predicate = #Predicate<ClipItem> { _ in true }
      let descriptor = FetchDescriptor<ClipItem>(predicate: predicate)
      let items = try modelContext.fetch(descriptor)
  
      print("ClipViewModel: Database items count = \(items.count)")
      print("ClipViewModel: filteredClipItems count = \(filteredClipItems.count)")
      
      for item in items {
        modelContext.delete(item)
      }
      try modelContext.save()
      print("ClipViewModel: All items cleared successfully")
  
      // 更新过滤后的项目列表
      await applyFilter()
      print("ClipViewModel: After applyFilter - filteredClipItems.count = \(filteredClipItems.count)")
    } catch {
      print("ClipViewModel: Error clearing all items: \(error)")
    }
  }
}
