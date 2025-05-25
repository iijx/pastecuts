import AppKit
import SwiftUI

// 内容类型枚举和相关辅助函数
enum ClipDisplayContentType {
  case rawText(String)
  case codeSnippet(String)
  case singleImage(NSImage)
  case multipleImages([NSImage], count: Int)
  case singleFile(URL, icon: NSImage)
  case multipleFiles(icon: NSImage, count: Int)
  case empty
  
  // 获取内容描述
  var description: String {
    switch self {
    case .rawText: return "文本"
    case .codeSnippet: return "代码片段"
    case .singleImage: return "图片"
    case let .multipleImages(_, count): return "\(count) 张图片"
    case let .singleFile(url, _): return url.lastPathComponent
    case let .multipleFiles(_, count): return "\(count) 个文件"
    case .empty: return "空内容"
    }
  }
  
  // 从剪贴板项目内容确定显示类型
  static func determineType(from item: ClipItem) -> ClipDisplayContentType {
    if item.contents.isEmpty {
      return .empty
    }
    
    // 提取内容
    let extractedContent = extractContentFromItem(item)
    let texts = extractedContent.texts
    let images = extractedContent.images
    let fileURLs = extractedContent.fileURLs
    let imageFileURLs = extractedContent.imageFileURLs
    
    // 处理图片内容
    if let imageType = processImageContent(imageFileURLs: imageFileURLs, images: images, texts: texts, fileURLs: fileURLs) {
      return imageType
    }
    
    // 处理文件内容
    if let fileType = processFileContent(fileURLs: fileURLs, texts: texts, images: images) {
      return fileType
    }
    
    // 处理文本内容
    if let textType = processTextContent(texts: texts, images: images, fileURLs: fileURLs) {
      return textType
    }
    
    // 处理混合内容
    if let mixedType = processMixedContent(fileURLs: fileURLs, images: images, texts: texts) {
      return mixedType
    }
    
    // 默认回退
    if let firstText = texts.first {
      return .rawText(firstText)
    }
    
    return .empty
  }
  
  // 提取内容辅助方法
  private static func extractContentFromItem(_ item: ClipItem) -> (texts: [String], images: [NSImage], fileURLs: [URL], imageFileURLs: [URL]) {
    var texts: [String] = []
    var images: [NSImage] = []
    var fileURLs: [URL] = []
    var imageFileURLs: [URL] = []
    
    for content in item.contents {
      switch content.contentType {
      case .text:
        if let text = content.getText() {
          texts.append(text)
        }
      case .image:
        if let imageData = content.getImageData(), let nsImage = NSImage(data: imageData) {
          images.append(nsImage)
        }
      case .file:
        if let url = content.getFileURL() {
          fileURLs.append(url)
          if isImageFile(url) {
            imageFileURLs.append(url)
          }
        }
      }
    }
    
    return (texts, images, fileURLs, imageFileURLs)
  }
  
  // 处理图片内容辅助方法
  private static func processImageContent(imageFileURLs: [URL], images: [NSImage], texts: [String], fileURLs: [URL]) -> ClipDisplayContentType? {
    if !imageFileURLs.isEmpty {
      let nsImages = imageFileURLs.compactMap { NSImage(contentsOf: $0) }
      if nsImages.count == 1 && images.isEmpty && texts.isEmpty && fileURLs.count == 1 {
        return .singleImage(nsImages[0])
      } else if !nsImages.isEmpty {
        return .multipleImages(Array(nsImages.prefix(3)), count: nsImages.count)
      }
    } else if !images.isEmpty {
      if images.count == 1 && texts.isEmpty && fileURLs.isEmpty {
        return .singleImage(images[0])
      } else {
        return .multipleImages(Array(images.prefix(3)), count: images.count)
      }
    }
    
    return nil
  }
  
  // 处理文件内容辅助方法
  private static func processFileContent(fileURLs: [URL], texts: [String], images: [NSImage]) -> ClipDisplayContentType? {
    if fileURLs.count == 1 && texts.isEmpty && images.isEmpty {
      let url = fileURLs[0]
      let icon = NSWorkspace.shared.icon(forFile: url.path)
      return .singleFile(url, icon: icon)
    } else if fileURLs.count > 1 && texts.isEmpty && images.isEmpty {
      let icon = NSWorkspace.shared.icon(forFiles: fileURLs.map { $0.path }) ?? NSImage(systemSymbolName: "doc.on.doc", accessibilityDescription: nil)!
      return .multipleFiles(icon: icon, count: fileURLs.count)
    }
    
    return nil
  }
  
  // 处理文本内容辅助方法
  private static func processTextContent(texts: [String], images: [NSImage], fileURLs: [URL]) -> ClipDisplayContentType? {
    if !texts.isEmpty && images.isEmpty && fileURLs.isEmpty {
      let fullText = texts.joined(separator: "\n")
      if isLikelyCode(fullText) {
        return .codeSnippet(fullText)
      } else {
        return .rawText(fullText)
      }
    }
    
    return nil
  }
  
  // 处理混合内容辅助方法
  private static func processMixedContent(fileURLs: [URL], images: [NSImage], texts: [String]) -> ClipDisplayContentType? {
    if fileURLs.count > 1 {
      let icon = NSWorkspace.shared.icon(forFiles: fileURLs.map { $0.path }) ?? NSImage(systemSymbolName: "doc.on.doc", accessibilityDescription: nil)!
      return .multipleFiles(icon: icon, count: fileURLs.count)
    }
    
    if fileURLs.count == 1 {
      let url = fileURLs[0]
      let icon = NSWorkspace.shared.icon(forFile: url.path)
      return .singleFile(url, icon: icon)
    }
    
    if !images.isEmpty && !texts.isEmpty {
      return .multipleImages(Array(images.prefix(3)), count: images.count)
    }
    
    return nil
  }
  
  // 辅助函数：判断是否为图片文件
  static func isImageFile(_ url: URL) -> Bool {
    let imageExtensions = ["jpg", "jpeg", "png", "gif", "bmp", "tiff", "webp", "heic", "heif"]
    return imageExtensions.contains(url.pathExtension.lowercased())
  }
  
  // 辅助函数：简单判断是否为代码
  static func isLikelyCode(_ text: String) -> Bool {
    let codeKeywords = ["func", "var", "let", "class", "struct", "if", "else", "for", "while", "return", "import", "public", "private", "static"]
    let codeSymbols = CharacterSet(charactersIn: "{}();.,<>[]:+-*/=%")
    
    var keywordCount = 0
    for keyword in codeKeywords {
      if text.lowercased().contains(keyword) {
        keywordCount += 1
      }
    }
    
    let symbolCount = text.unicodeScalars.filter { codeSymbols.contains($0) }.count
    
    // 简单启发式：包含一定数量的关键字或符号，并且可能包含换行符
    return (keywordCount > 2 || symbolCount > 10) && text.contains("\n")
  }
}
