//
//  StorageService.swift
//  pastecuts
//
//  Created by huan li on 2025/1/30.
//

import Foundation

enum StorageError: Error {
  case encodingFailed
  case decodingFailed
  case fileWriteFailed
  case fileReadFailed
  case directoryCreationFailed
}

class StorageService {
  private let fileManager = FileManager.default
  private let encoder = JSONEncoder()
  private let decoder = JSONDecoder()
  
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
  
  private var clipItemsURL: URL {
    return appDirectory.appendingPathComponent("clip_items.json")
  }
  
  private var tagsURL: URL {
    return appDirectory.appendingPathComponent("tags.json")
  }
  
  // MARK: - Clip Items
  
  func saveClipItems(_ items: [ClipItem]) {
    do {
      let data = try encoder.encode(items)
      try data.write(to: clipItemsURL)
    } catch {
      print("Error saving clip items: \(error)")
    }
  }
  
  func loadClipItems() -> [ClipItem]? {
    guard fileManager.fileExists(atPath: clipItemsURL.path) else {
      return nil
    }
    
    do {
      let data = try Data(contentsOf: clipItemsURL)
      return try decoder.decode([ClipItem].self, from: data)
    } catch {
      print("Error loading clip items: \(error)")
      return nil
    }
  }
  
  // MARK: - Tags
  
  func saveTags(_ tags: [Tag]) {
    do {
      let data = try encoder.encode(tags)
      try data.write(to: tagsURL)
    } catch {
      print("Error saving tags: \(error)")
    }
  }
  
  func loadTags() -> [Tag]? {
    guard fileManager.fileExists(atPath: tagsURL.path) else {
      return nil
    }
    
    do {
      let data = try Data(contentsOf: tagsURL)
      return try decoder.decode([Tag].self, from: data)
    } catch {
      print("Error loading tags: \(error)")
      return nil
    }
  }
  
  // MARK: - iCloud Integration
  
  func enableiCloudSync() {
    // 实现iCloud同步功能
  }
}