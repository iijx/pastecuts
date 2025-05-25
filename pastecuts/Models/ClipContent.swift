//
//  ClipContent.swift
//  pastecuts
//
//  Created by huan li on 2025/5/25.
//

import Foundation
import AppKit
import SwiftData

enum ContentType: String, Codable {
  case text, image, file
}

// This class is used for SwiftData storage
@Model
final class ClipContent {
  var id: UUID
  var contentType: ContentType
  var textContent: String?
  var fileURL: URL?
  var isExternalReference: Bool
  
  init(id: UUID = UUID(), contentType: ContentType, textContent: String? = nil, fileURL: URL? = nil, isExternalReference: Bool = false) {
    self.id = id
    self.contentType = contentType
    self.textContent = textContent
    self.fileURL = fileURL
    self.isExternalReference = isExternalReference
  }
  
  // Factory methods for creating different content types
  static func createTextContent(text: String) -> ClipContent {
    // Check if text is larger than 5KB
    if text.utf8.count > 5 * 1024 {
      // Store in sandbox file system
      let fileName = UUID().uuidString + ".txt"
      let fileManager = FileManager.default
      let documentsDirectory = fileManager.urls(for: .documentDirectory, in: .userDomainMask).first!
      let contentDirectory = documentsDirectory.appendingPathComponent("ClipContents", isDirectory: true)
      
      // Create directory if it doesn't exist
      try? fileManager.createDirectory(at: contentDirectory, withIntermediateDirectories: true)
      
      let fileURL = contentDirectory.appendingPathComponent(fileName)
      try? text.write(to: fileURL, atomically: true, encoding: .utf8)
      
      return ClipContent(contentType: .text, fileURL: fileURL, isExternalReference: false)
    } else {
      // Store directly in SwiftData
      return ClipContent(contentType: .text, textContent: text, isExternalReference: false)
    }
  }
  
  static func createImageContent(imageData: Data?, fileURL: URL? = nil) -> ClipContent {
    // If we have a file URL reference, just store that
    if let url = fileURL, url.isFileURL {
      return ClipContent(contentType: .image, fileURL: url, isExternalReference: true)
    }
    
    // If we have image data, store it in the sandbox
    if let data = imageData {
      let fileName = UUID().uuidString + ".png"
      let fileManager = FileManager.default
      let documentsDirectory = fileManager.urls(for: .documentDirectory, in: .userDomainMask).first!
      let contentDirectory = documentsDirectory.appendingPathComponent("ClipContents", isDirectory: true)
      
      // Create directory if it doesn't exist
      try? fileManager.createDirectory(at: contentDirectory, withIntermediateDirectories: true)
      
      let fileURL = contentDirectory.appendingPathComponent(fileName)
      try? data.write(to: fileURL)
      
      return ClipContent(contentType: .image, fileURL: fileURL, isExternalReference: false)
    }
    
    // Fallback case
    return ClipContent(contentType: .image, isExternalReference: false)
  }
  
  static func createFileContent(fileURL: URL) -> ClipContent {
    // For files, we only store the reference path
    return ClipContent(contentType: .file, fileURL: fileURL, isExternalReference: true)
  }
  
  // Helper methods to access content
  func getText() -> String? {
    if let text = textContent {
      return text
    } else if let url = fileURL, contentType == .text, !isExternalReference {
      return try? String(contentsOf: url, encoding: .utf8)
    }
    return nil
  }
  
  func getImageData() -> Data? {
    if let url = fileURL {
      // Using non-deprecated method for macOS 15
      return try? Data(contentsOf: url, options: .mappedIfSafe)
    }
    return nil
  }
  
  func getFileURL() -> URL? {
    return fileURL
  }
  
  // Helper method to get preview content
  var previewContent: String {
    switch contentType {
    case .text:
      guard let text = getText() else { return "" }
      let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
      let preview = String(trimmed.prefix(100))
      return preview.replacingOccurrences(of: "\n", with: " ")
    case .image:
      return "图片"
    case .file:
      return fileURL?.lastPathComponent ?? "文件"
    }
  }
}
