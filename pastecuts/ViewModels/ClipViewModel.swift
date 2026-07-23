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
    clipService = ClipService.shared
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
    Task {
      await refreshItems()
    }
  }

  func refreshItems() async {
    await applyFilter()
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
      var descriptor = FetchDescriptor<ClipItem>(
        sortBy: [SortDescriptor(\ClipItem.createdAt, order: .reverse)]
      )
      descriptor.fetchLimit = 10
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
    let searchText = appState.searchText.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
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

    var descriptor = FetchDescriptor<ClipItem>(
      predicate: finalPredicate,
      sortBy: [SortDescriptor(\ClipItem.createdAt, order: .reverse)]
    )
    descriptor.fetchLimit = 50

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
      copySingleContent(contents[0], to: pasteboard)
    } else {
      copyMultipleContents(contents, to: pasteboard)
    }

    // 标记此次剪贴板变化为自己产生的，避免 ClipService 重复捕获
    clipService.markSelfChange()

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

  private func copySingleContent(_ content: ClipContent, to pasteboard: NSPasteboard) {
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
      // 按原始格式写入剪贴板，保留富文本格式信息
      if let filePath = content.filePath,
         let data = try? Data(contentsOf: URL(fileURLWithPath: filePath)) {
        switch content.richTextFormat {
        case .html:
          if let htmlString = String(data: data, encoding: .utf8) {
            pasteboard.setString(htmlString, forType: .html)
            // 同时写入纯文本作为 fallback
            pasteboard.setString(htmlString, forType: .string)
          }
        case .rtf:
          pasteboard.setData(data, forType: .rtf)
        case .rtfd:
          pasteboard.setData(data, forType: NSPasteboard.PasteboardType("com.apple.rtfd"))
        case .webArchive:
          pasteboard.setData(data, forType: NSPasteboard.PasteboardType("com.apple.webarchive"))
        case .attributed:
          pasteboard.setData(data, forType: .rtf)
        case .none:
          // fallback to plain text
          if let text = content.getText() {
            pasteboard.setString(text, forType: .string)
          }
        }
      } else if let text = content.getText() {
        // fallback: 如果文件读取失败，降级为纯文本
        pasteboard.setString(text, forType: .string)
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
      // 标记此次剪贴板变化为自己产生的
      clipService.markSelfChange()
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

  func removeItem(withId id: UUID) async {
    guard let modelContext = modelContext else {
      print("ClipViewModel: ModelContext is nil")
      return
    }

    do {
      // 先从 UI 列表中移除，避免在删除过程中访问
      filteredClipItems.removeAll { $0.id == id }
      if activeId == id {
        activeId = nil
      }
      
      let predicate = #Predicate<ClipItem> { item in
        item.id == id
      }
      let descriptor = FetchDescriptor<ClipItem>(predicate: predicate)
      let items = try modelContext.fetch(descriptor)

      if let item = items.first {
        // 先清理该项目的所有 contents 文件
        // 通过直接查询 ClipContent 来避免通过关系访问
        let contentPredicate = #Predicate<ClipContent> { content in
          content.clipItem?.id == id
        }
        let contentDescriptor = FetchDescriptor<ClipContent>(predicate: contentPredicate)
        let contents = try modelContext.fetch(contentDescriptor)
        
        for content in contents {
          content.cleanupFile()
        }
        
        modelContext.delete(item)
        try modelContext.save()
        print("ClipViewModel: Item removed successfully")
      }
    } catch {
      print("ClipViewModel: Error removing item: \(error)")
      // 发生错误时重新应用过滤器
      await applyFilter()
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
    
    // 关键：立即清空 UI 引用，防止在删除过程中访问已删除的对象
    filteredClipItems = []
    activeId = nil
    
    // 等待 SwiftUI 完成视图更新，确保不会访问即将删除的对象
    // SwiftUI 的视图更新是异步的，需要给足够的时间让所有视图完全更新
    try? await Task.sleep(nanoseconds: 200_000_000) // 0.2 秒
    
    print("ClipViewModel: UI cleared, proceeding with deletion")
    
    do {
      // 1. 先清理所有物理文件 (Cleanup physical files first)
      // 直接获取所有 ClipContent，避免通过 item.contents 关系访问导致的 detached context 错误
      let contentDescriptor = FetchDescriptor<ClipContent>()
      let allContents = try modelContext.fetch(contentDescriptor)
      
      print("ClipViewModel: Found \(allContents.count) content items to inspect for cleanup")
      
      for content in allContents {
        content.cleanupFile()
      }
      
      // 2. 删除所有 ClipItem (Delete all items)
      // ClipItem 删除会自动级联删除 ClipContent 数据库记录 (Cascade delete will handle DB records)
      let itemDescriptor = FetchDescriptor<ClipItem>()
      let allItems = try modelContext.fetch(itemDescriptor)
  
      print("ClipViewModel: Found \(allItems.count) clip items to delete")
      
      for item in allItems {
        modelContext.delete(item)
      }
      
      try modelContext.save()
      print("ClipViewModel: All items cleared successfully")
  
      // 最后再次确认清空状态
      print("ClipViewModel: After clearing - filteredClipItems.count = \(filteredClipItems.count)")
    } catch {
      print("ClipViewModel: Error clearing all items: \(error)")
      // 发生错误时也确保 UI 是清空状态
      filteredClipItems = []
      activeId = nil
    }
  }
  
  // MARK: - 清理过期数据
  
  /// 清理过期的剪贴板项
  /// 根据用户设置的历史保存时长，删除过期的数据
  func cleanupExpiredItems() async {
    guard let modelContext = modelContext else {
      print("ClipViewModel: ModelContext is nil")
      return
    }
    
    // 从 UserDefaults 读取保存时长（天数）
    let maxRetentionDays = UserDefaults.standard.integer(forKey: "maxRetentionDays")
    let retentionDays = maxRetentionDays > 0 ? maxRetentionDays : 30 // 默认30天
    
    // 计算过期时间点
    let expirationDate = Calendar.current.date(byAdding: .day, value: -retentionDays, to: Date()) ?? Date()
    let now = Date()
    
    print("ClipViewModel: Cleaning up items older than \(retentionDays) days (before \(expirationDate))")
    
    do {
      // 查询所有过期的项
      let predicate = #Predicate<ClipItem> { item in
        (item.createdAt ?? now) < expirationDate
      }
      
      let descriptor = FetchDescriptor<ClipItem>(predicate: predicate)
      let expiredItems = try modelContext.fetch(descriptor)
      
      guard !expiredItems.isEmpty else {
        print("ClipViewModel: No expired items found")
        return
      }
      
      print("ClipViewModel: Found \(expiredItems.count) expired items to delete")
      
      // 收集所有要删除的 item ID
      let itemIds = expiredItems.map { $0.id }
      
      // 查询所有相关的 ClipContent 进行清理
      let allContentsDescriptor = FetchDescriptor<ClipContent>()
      let allContents = try modelContext.fetch(allContentsDescriptor)
      
      // 过滤出属于过期项的内容并清理文件
      for content in allContents {
        if let clipItemId = content.clipItem?.id, itemIds.contains(clipItemId) {
          content.cleanupFile()
        }
      }
      
      // 删除所有过期的数据库记录
      for item in expiredItems {
        modelContext.delete(item)
      }
      
      try modelContext.save()
      print("ClipViewModel: Successfully deleted \(expiredItems.count) expired items")
      
      // 刷新列表
      await applyFilter()
    } catch {
      print("ClipViewModel: Error cleaning up expired items: \(error)")
    }
  }
}
