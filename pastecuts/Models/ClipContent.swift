import Foundation
import SwiftData
import SwiftUI

// 内容类型枚举和相关辅助函数
enum ClipContentType: String, Codable {
  case richText  // （无论是 html/rtf/rtfd/nsattr）
  case text // 纯文本
  case color
  case link
  case image
  case file
}
enum RichTextFormat: String, Codable {
  case html
  case rtf
  case rtfd
  case attributed
  case webArchive
}

// This class is used for SwiftData storage
@Model
final class ClipContent {
  var id: UUID = UUID()

  var type: ClipContentType = ClipContentType.text

  // 文本类型
  var text: String?
  var isLikelyCode: Bool = false // 是否是代码

  // 富文本类型
  var richTextFormat: RichTextFormat? // 富文本格式

  // 文件类型
  var filePath: String?               // 文件路径
  var sandboxFilePath: String?        // 沙盒文件路径

  @Relationship(deleteRule: .nullify)
  var clipItem: ClipItem?

  init(
    id: UUID = UUID(), type: ClipContentType, text: String? = nil, filePath: String? = nil,
     sandboxFilePath: String? = nil, isLikelyCode: Bool = false, richTextFormat: RichTextFormat? = nil
  ) {
    self.id = id
    self.type = type
    self.text = text
    self.filePath = filePath
    self.sandboxFilePath = sandboxFilePath
    self.isLikelyCode = isLikelyCode
    self.richTextFormat = richTextFormat
  }

  // Factory methods for creating different content types
  static func isLikelyCode(text: String) -> Bool {
    // 简单判断是否为代码，可根据需要补充更复杂的规则
    let codeIndicators = [";", "{", "}", "func ", "class ", "var ", "let ", "if ", "else", "for ", "while ", "public ", "private ", "#include", "import ", "def ", "return ", "//", "/*", "*/", "<html>", "</html>", "console.log", "System.out."]
    let lines = text.components(separatedBy: "\n")
    let indicatorCount = codeIndicators.filter { text.contains($0) }.count
    let hasIndent = lines.contains { $0.hasPrefix("    ") || $0.hasPrefix("\t") }
    let isCodeBlock = text.trimmingCharacters(in: .whitespacesAndNewlines).hasPrefix("```")
    return indicatorCount >= 2 || hasIndent || isCodeBlock
  }

  static func isColor(text: String) -> Bool {
    let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
    
    // 匹配 #RRGGBB, #RGB, #RRGGBBAA, #RGBA
    let hexPattern = "^#([a-f0-9]{6}|[a-f0-9]{3}|[a-f0-9]{8}|[a-f0-9]{4})$"
    
    // 匹配 rgb(...) 或 rgba(...)
    let rgbPattern = "^rgba?\\(\\s*\\d{1,3}\\s*,\\s*\\d{1,3}\\s*,\\s*\\d{1,3}(?:\\s*,\\s*[0-1](?:\\.\\d+)?)?\\s*\\)$"
    
    // 匹配 hsl(...) 或 hsla(...)
    let hslPattern = "^hsla?\\(\\s*\\d{1,3}\\s*,\\s*\\d{1,3}%?\\s*,\\s*\\d{1,3}%?(?:\\s*,\\s*[0-1](?:\\.\\d+)?)?\\s*\\)$"
    
    // 匹配颜色关键字
    let colorKeywords = [
      "black", "white", "red", "green", "blue", "yellow", "purple", "orange",
      "pink", "brown", "gray", "grey", "cyan", "magenta", "transparent"
    ]
    
    // 检查是否是颜色关键字
    if colorKeywords.contains(trimmed) {
      return true
    }
    
    // 检查是否符合颜色格式
    let hexMatch = trimmed.range(of: hexPattern, options: .regularExpression) != nil
    let rgbMatch = trimmed.range(of: rgbPattern, options: .regularExpression) != nil
    let hslMatch = trimmed.range(of: hslPattern, options: .regularExpression) != nil
    
    return hexMatch || rgbMatch || hslMatch
  }

  static func isLink(text: String) -> Bool {
    let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
    
    // 检查文本是否只包含单个链接，不能有其他内容
    // 1. 检查是否包含空格或换行符（表示可能有多个词或内容）
    if trimmed.contains(" ") || trimmed.contains("\n") || trimmed.contains("\t") {
      return false
    }
    
    // 2. 检查是否包含完整的协议
    let hasProtocol = trimmed.hasPrefix("http://") || trimmed.hasPrefix("https://") || 
                     trimmed.hasPrefix("ftp://") || trimmed.hasPrefix("file://")
    
    if hasProtocol {
      // 有协议的情况下，检查是否是有效的URL格式
      let urlPattern = "^(https?|ftp|file)://[^\\s/$.?#].[^\\s]*$"
      return trimmed.range(of: urlPattern, options: .regularExpression) != nil
    }
    
    // 3. 检查是否是没有协议的网址
    // 必须包含至少一个点
    let containsDot = trimmed.contains(".")
    
    if !containsDot {
      return false
    }
    
    // 4. 检查是否符合基本的域名格式
    let domainPattern = "^[a-zA-Z0-9][a-zA-Z0-9-]*[a-zA-Z0-9]*\\.[a-zA-Z]{2,}(?:\\/[^\\s]*)?$"
    let isDomainFormat = trimmed.range(of: domainPattern, options: .regularExpression) != nil
    
    // 5. 检查常见的顶级域名
    let commonTLDs = [".com", ".org", ".net", ".edu", ".gov", ".cn", ".jp", ".uk", ".de", ".fr", ".it", ".es", ".ru", ".br", ".in", ".au", ".ca", ".mx", ".kr", ".tw", ".hk", ".sg", ".th", ".my", ".ph", ".vn", ".id", ".nz", ".za", ".io", ".co", ".me", ".tv", ".cc", ".ws"]
    let hasCommonTLD = commonTLDs.contains { trimmed.lowercased().contains($0) }
    
    // 6. 检查是否以 www. 开头
    let startsWithWWW = trimmed.lowercased().hasPrefix("www.")
    
    // 7. 检查 IP 地址格式
    let ipPattern = "^(?:(?:25[0-5]|2[0-4][0-9]|[01]?[0-9][0-9]?)\\.){3}(?:25[0-5]|2[0-4][0-9]|[01]?[0-9][0-9]?)(?::[0-9]{1,5})?(?:\\/[^\\s]*)?$"
    let isIPAddress = trimmed.range(of: ipPattern, options: .regularExpression) != nil
    
    // 8. 检查 localhost 或本地地址
    let localhostPattern = "^localhost(?::[0-9]{1,5})?(?:\\/[^\\s]*)?$"
    let isLocalhost = trimmed.lowercased().range(of: localhostPattern, options: .regularExpression) != nil || 
                     trimmed.hasPrefix("127.0.0.1")
    
    // 综合判断：必须是纯粹的链接格式
    return isDomainFormat || hasCommonTLD || startsWithWWW || isIPAddress || isLocalhost
  }
  // 创建文本内容的工厂方法
  static func createTextContent(text: String) -> ClipContent {
    // 检查文本是否可能是代码
    let isCode = isLikelyCode(text: text)
    
    // 检查文本大小是否超过 5KB (5 * 1024 字节)
    if text.utf8.count > 5 * 1024 {
      // 如果文本过大，存储到沙盒文件系统中
      // 生成唯一的文件名
      let fileName = UUID().uuidString + ".txt"
      // 获取文件管理器实例
      let fileManager = FileManager.default
      // 获取文档目录路径
      let documentsDirectory = fileManager.urls(for: .documentDirectory, in: .userDomainMask).first!
      // 创建内容存储目录路径
      let contentDirectory = documentsDirectory.appendingPathComponent("ClipContents", isDirectory: true)

      // 如果目录不存在则创建目录（包括中间目录）
      do {
        try fileManager.createDirectory(at: contentDirectory, withIntermediateDirectories: true)
      } catch {
        // 目录创建失败时的错误处理，降级为直接存储文本
        print("Failed to create directory: \(error)")
        return ClipContent(type: .text, text: text, isLikelyCode: isCode)
      }

      // 构建完整的文件路径
      let fileURL = contentDirectory.appendingPathComponent(fileName)
      // 尝试将文本写入文件
      do {
        try text.write(to: fileURL, atomically: true, encoding: .utf8)
        // 文件写入成功，提取前200字符作为预览文本
        let previewText = String(text.prefix(500))
        // 返回文件路径类型的内容，同时保存预览文本
        return ClipContent(type: .text, text: previewText, sandboxFilePath: fileURL.path, isLikelyCode: isCode)
      } catch {
        // 文件写入失败时的错误处理，降级为直接存储文本
        print("Failed to write text to file: \(error)")
        return ClipContent(type: .text, text: text, isLikelyCode: isCode)
      }
    } else {
      // 文本大小在限制范围内，直接存储在 SwiftData 中
      // 检查文本是否为颜色值
      let isColor = isColor(text: text)
      // 根据是否为颜色确定内容类型
      let type: ClipContentType = isColor ? .color : ( isLink(text: text) ? .link : .text);
      // 直接在 SwiftData 中存储文本内容
      return ClipContent(type: type, text: text, isLikelyCode: isCode)
    }
  }

  static func createImageContent(imageData: Data?, fileURL: URL? = nil) -> ClipContent {
    // If we have a file URL reference, just store that
    if let url = fileURL, url.isFileURL {
      return ClipContent(type: .image, filePath: url.path)
    }

    // If we have image data, store it in the sandbox
    if let data = imageData {
      let fileName = UUID().uuidString + ".png"
      let fileManager = FileManager.default
      let documentsDirectory = fileManager.urls(for: .documentDirectory, in: .userDomainMask).first!
      let contentDirectory = documentsDirectory.appendingPathComponent(
        "ClipContents", isDirectory: true)

      // Create directory if it doesn't exist
      try? fileManager.createDirectory(at: contentDirectory, withIntermediateDirectories: true)

      let fileURL = contentDirectory.appendingPathComponent(fileName)
      try? data.write(to: fileURL)

      return ClipContent(type: .image, sandboxFilePath: fileURL.path)
    }

    // Fallback case
    return ClipContent(type: .image)
  }

  static func isImageFile(url: URL) -> Bool {
    if #available(macOS 11.0, *) {
        if let type = try? url.resourceValues(forKeys: [.contentTypeKey]).contentType {
            return type.conforms(to: .image)
        }
    }

    // fallback to extension check
    let ext = url.pathExtension.lowercased()
    let imageExtensions = ["png", "jpg", "jpeg", "gif", "heic", "webp", "tiff", "bmp", "ico"]
    return imageExtensions.contains(ext)
  }

  static func createFileContent(fileURL: URL, checkIsNeedCache: Bool = true) -> ClipContent {
    // 检查是否需要缓存
    // 目前需求：只有图片文件才需要缓存
    if checkIsNeedCache && isImageFile(url: fileURL) {
      // 图片文件需要缓存到沙盒中
      let fileManager = FileManager.default
      let documentsDirectory = fileManager.urls(for: .documentDirectory, in: .userDomainMask).first!
      let contentDirectory = documentsDirectory.appendingPathComponent("ClipContents", isDirectory: true)
      
      do {
        // 确保目录存在
        try fileManager.createDirectory(at: contentDirectory, withIntermediateDirectories: true, attributes: nil)
        
        // 生成唯一文件名，保留原始扩展名
        let fileExtension = fileURL.pathExtension
        let fileName = UUID().uuidString + "." + fileExtension
        let destinationURL = contentDirectory.appendingPathComponent(fileName)
        
        // 复制文件到沙盒
        try fileManager.copyItem(at: fileURL, to: destinationURL)
        
        // 返回带有沙盒路径的内容
        return ClipContent(type: .file, filePath: fileURL.path, sandboxFilePath: destinationURL.path)
      } catch {
        print("缓存图片文件失败: \(error)")
        // 如果缓存失败，回退到外部引用
        return ClipContent(type: .file, filePath: fileURL.path)
      }
    }
    
    // 非图片文件或不需要缓存，使用外部引用
    return ClipContent(type: .file, filePath: fileURL.path)
  }

  /// 通用创建富文本内容方法
  /// - Parameters:
  ///   - dataOrString: 内容数据（Data 或 String，取决于 richTextFormat）
  ///   - richTextFormat: 富文本格式（html、rtf、rtfd、attributed、webArchive）
  /// - Returns: ClipContent
  static func createRichContent(_ dataOrString: Any, richTextFormat: RichTextFormat) -> ClipContent {
    let fileManager = FileManager.default
    let documentsDirectory = fileManager.urls(for: .documentDirectory, in: .userDomainMask).first!
    let contentDirectory = documentsDirectory.appendingPathComponent("ClipContents", isDirectory: true)
    try? fileManager.createDirectory(at: contentDirectory, withIntermediateDirectories: true)
    
    let fileExtension: String
    switch richTextFormat {
    case .html:
      fileExtension = "html"
    case .rtf:
      fileExtension = "rtf"
    case .rtfd:
      fileExtension = "rtfd"
    case .attributed:
      fileExtension = "nsattr"
    case .webArchive:
      fileExtension = "webarchive"
    }
    let fileName = UUID().uuidString + "." + fileExtension
    let fileURL = contentDirectory.appendingPathComponent(fileName)
    
    switch richTextFormat {
    case .html:
      if let html = dataOrString as? String {
        try? html.write(to: fileURL, atomically: true, encoding: .utf8)
      }
    case .rtf, .rtfd, .webArchive, .attributed:
      if let data = dataOrString as? Data {
        try? data.write(to: fileURL)
      }
    }
    return ClipContent(type: .richText, filePath: fileURL.path, richTextFormat: richTextFormat)
  }

  // Helper methods to access content
  func getText() -> String? {
    if let text = text {
      return text
    } else if let path = filePath, type == .text {
      return try? String(contentsOf: URL(fileURLWithPath: path), encoding: .utf8)
    }
    return nil
  }

  func getImageData() -> Data? {
    if let path = sandboxFilePath,
       let nsImage = NSImage(contentsOfFile: path),
       let tiffData = nsImage.tiffRepresentation {
      return tiffData
    }
    return nil
  }

  func getFileURL() -> URL? {
    if let path = filePath {
      return URL(fileURLWithPath: path)
    }
    return nil
  }

  // Helper method to get preview content
  var previewContent: String {
    switch type {
    case .text:
      guard let text = getText() else { return "" }
      let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
      let preview = String(trimmed.prefix(100))
      return preview.replacingOccurrences(of: "\n", with: " ")
    case .image:
      return "图片"
    case .file:
      return "文件"
    default:
      return ""
    }
  }

  // Cleanup physical file
  func cleanupFile() {
    guard let path = sandboxFilePath else { return }
    let fileManager = FileManager.default
    if fileManager.fileExists(atPath: path) {
      do {
        try fileManager.removeItem(atPath: path)
        print("Deleted file at: \(path)")
      } catch {
        print("Failed to delete file at \(path): \(error)")
      }
    }
  }
}
