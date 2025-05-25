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
    
    var texts: [String] = []
    var images: [NSImage] = []
    var fileURLs: [URL] = []
    var imageFileURLs: [URL] = []
    
    for content in item.contents {
      switch content {
      case let .text(text):
        texts.append(text)
      case let .image(data):
        if let nsImage = NSImage(data: data) {
          images.append(nsImage)
        }
      case let .file(url):
        fileURLs.append(url)
        if isImageFile(url) {
          imageFileURLs.append(url)
        }
      }
    }
    
    // 规则 1: 优先处理图片文件和图片数据
    if !imageFileURLs.isEmpty {
      let nsImages = imageFileURLs.compactMap { NSImage(contentsOf: $0) }
      if nsImages.count == 1 && images.isEmpty && texts.isEmpty && fileURLs.count == 1 { // 单个图片文件
        return .singleImage(nsImages[0])
      } else if !nsImages.isEmpty { // 多个图片文件，或图片文件与其他内容混合，优先展示为多图片
        return .multipleImages(Array(nsImages.prefix(3)), count: nsImages.count)
      }
    } else if !images.isEmpty { // 没有图片文件，但有图片数据
      if images.count == 1 && texts.isEmpty && fileURLs.isEmpty {
        return .singleImage(images[0])
      } else {
        return .multipleImages(Array(images.prefix(3)), count: images.count)
      }
    }
    
    // 规则 2: 处理非图片文件
    if fileURLs.count == 1 && texts.isEmpty && images.isEmpty { // 单个普通文件
      let url = fileURLs[0]
      let icon = NSWorkspace.shared.icon(forFile: url.path)
      return .singleFile(url, icon: icon)
    } else if fileURLs.count > 1 && texts.isEmpty && images.isEmpty { // 多个普通文件
      let icon = NSWorkspace.shared.icon(forFiles: fileURLs.map { $0.path }) ?? NSImage(systemSymbolName: "doc.on.doc", accessibilityDescription: nil)!
      return .multipleFiles(icon: icon, count: fileURLs.count)
    }
    
    // 规则 3: 处理文本 (包括代码)
    if !texts.isEmpty && images.isEmpty && fileURLs.isEmpty {
      let fullText = texts.joined(separator: "\n")
      if isLikelyCode(fullText) {
        return .codeSnippet(fullText)
      } else {
        return .rawText(fullText)
      }
    }
    
    // 规则 4: 混合内容，尝试提取主导类型或显示为多文件
    // 如果有多个文件（包括图片文件和其他文件），优先显示为多文件
    if fileURLs.count > 1 {
      let icon = NSWorkspace.shared.icon(forFiles: fileURLs.map { $0.path }) ?? NSImage(systemSymbolName: "doc.on.doc", accessibilityDescription: nil)!
      return .multipleFiles(icon: icon, count: fileURLs.count)
    }
    // 如果只有一个文件，但混合了文本或图片数据，显示为单个文件
    if fileURLs.count == 1 {
      let url = fileURLs[0]
      let icon = NSWorkspace.shared.icon(forFile: url.path)
      return .singleFile(url, icon: icon)
    }
    // 如果只有文本和图片数据混合，显示为多图片
    if !images.isEmpty && !texts.isEmpty {
      return .multipleImages(Array(images.prefix(3)), count: images.count)
    }
    
    // 默认回退到空或第一个文本内容
    if let firstText = texts.first {
      return .rawText(firstText)
    }
    
    return .empty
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
