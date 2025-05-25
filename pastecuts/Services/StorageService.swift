//
//  StorageService.swift
//  pastecuts
//
//  Created by huan li on 2025/1/30.
//

import Foundation
import SwiftData

enum StorageError: Error {
  case modelContainerCreationFailed
  case modelContextError
  case fileWriteFailed
  case fileReadFailed
  case directoryCreationFailed
}

class StorageService {
  private let fileManager = FileManager.default
  private var modelContainer: ModelContainer?
  private var modelContext: ModelContext?
  
  // 文档目录用于存储大型文本和图片文件
  private var documentsDirectory: URL {
    fileManager.urls(for: .documentDirectory, in: .userDomainMask)[0]
  }
  
  private var appDirectory: URL {
    let directory = documentsDirectory.appendingPathComponent("Pastecuts", isDirectory: true)
    
    if !fileManager.fileExists(atPath: directory.path) {
      do {
        try fileManager.createDirectory(at: directory, withIntermediateDirectories: true)
      } catch {
        print("Error creating app directory: \(error)")
      }
    }
    
    return directory
  }
  
  // 内容目录用于存储大型文本和图片
  var contentDirectory: URL {
    let directory = appDirectory.appendingPathComponent("ClipContents", isDirectory: true)
    
    if !fileManager.fileExists(atPath: directory.path) {
      do {
        try fileManager.createDirectory(at: directory, withIntermediateDirectories: true)
      } catch {
        print("Error creating content directory: \(error)")
      }
    }
    
    return directory
  }
  
  init() {
    setupSwiftData()
  }
  
  private func setupSwiftData() {
    do {
      // 创建 SwiftData 模型容器
      let schema = Schema([ClipItem.self, ClipContent.self, ClipTag.self])
      let config = ModelConfiguration("PastecutsDatabase", schema: schema)
      modelContainer = try ModelContainer(for: schema, configurations: [config])
      
      if let container = modelContainer {
        modelContext = ModelContext(container)
      }
    } catch {
      print("Error setting up SwiftData: \(error)")
    }
  }
  
  // MARK: - Clip Items
  
  func saveClipItem(_ item: ClipItem) {
    guard let context = modelContext else { return }
    context.insert(item)
    saveContext()
  }
  
  func fetchClipItems() -> [ClipItem] {
    guard let context = modelContext else { return [] }
    
    do {
      let descriptor = FetchDescriptor<ClipItem>(sortBy: [SortDescriptor(\ClipItem.createdAt, order: .reverse)])
      return try context.fetch(descriptor)
    } catch {
      print("Error fetching clip items: \(error)")
      return []
    }
  }
  
  func deleteClipItem(_ item: ClipItem) {
    guard let context = modelContext else { return }
    context.delete(item)
    saveContext()
  }
  
  // MARK: - Tags
  
  func saveClipTag(_ clipTag: ClipTag) {
    guard let context = modelContext else { return }
    context.insert(clipTag)
    saveContext()
  }
  
  func fetchClipTags() -> [ClipTag] {
    guard let context = modelContext else { return [] }
    
    do {
      let descriptor = FetchDescriptor<ClipTag>(sortBy: [SortDescriptor(\ClipTag.name)])
      return try context.fetch(descriptor)
    } catch {
      print("Error fetching tags: \(error)")
      return []
    }
  }
  
  func deleteClipTag(_ clipTag: ClipTag) {
    guard let context = modelContext else { return }
    context.delete(clipTag)
    saveContext()
  }
  
  // MARK: - Helper Methods
  
  private func saveContext() {
    guard let context = modelContext else { return }
    
    do {
      try context.save()
    } catch {
      print("Error saving context: \(error)")
    }
  }
  
  // MARK: - Migration
  
  func migrateOldDataIfNeeded() {
    // 这里可以添加从旧的 JSON 文件迁移到 SwiftData 的代码
    // 检查是否存在旧的 JSON 文件，如果存在则迁移
  }
  
  // MARK: - iCloud Integration
  
  func enableiCloudSync() {
    // 实现 iCloud 同步功能
    // 注意：SwiftData 可以通过 CloudKit 进行同步，需要额外配置
  }
}