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
  var textPath: String? // 要用于搜索，所以单独存储
  var isLikelyCode: Bool = false // 是否是代码

  // 富文本类型
  var richTextFormat: RichTextFormat? // 富文本格式

  // 文件类型
  var filePath: String?                     // 文件路径
  var fileIsExternalReference: Bool = false // 是否是外部引用，如果是，说明是用户的文件，那么这个文件不会被删除， 如果不是，说明是应用生成的副本，那么这个文件会在3个月后被删除

  @Relationship(deleteRule: .nullify)
  var clipItem: ClipItem?

  init(
    id: UUID = UUID(), type: ClipContentType, text: String? = nil, textPath: String? = nil, filePath: String? = nil,
    fileIsExternalReference: Bool = false, isLikelyCode: Bool = false, richTextFormat: RichTextFormat? = nil
  ) {
    self.id = id
    self.type = type
    self.text = text
    self.textPath = textPath
    self.filePath = filePath
    self.fileIsExternalReference = fileIsExternalReference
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

  static func createTextContent(text: String) -> ClipContent {
    let isCode = isLikelyCode(text: text)
    
    // Check if text is larger than 5KB
    if text.utf8.count > 5 * 1024 {
      // Store in sandbox file system
      let fileName = UUID().uuidString + ".txt"
      let fileManager = FileManager.default
      let documentsDirectory = fileManager.urls(for: .documentDirectory, in: .userDomainMask).first!
      let contentDirectory = documentsDirectory.appendingPathComponent(
        "ClipContents", isDirectory: true)

      // Create directory if it doesn't exist
      try? fileManager.createDirectory(at: contentDirectory, withIntermediateDirectories: true)

      let fileURL = contentDirectory.appendingPathComponent(fileName)
      try? text.write(to: fileURL, atomically: true, encoding: .utf8)

      return ClipContent(type: .text, textPath: fileURL.path, fileIsExternalReference: false, isLikelyCode: isCode)
    } else {
      let isColor = isColor(text: text)
      let type: ClipContentType = isColor ? .color : .text
      // Store directly in SwiftData
      return ClipContent(type: type, text: text, fileIsExternalReference: false, isLikelyCode: isCode)
    }
  }

  static func createImageContent(imageData: Data?, fileURL: URL? = nil) -> ClipContent {
    // If we have a file URL reference, just store that
    if let url = fileURL, url.isFileURL {
      return ClipContent(type: .image, filePath: url.path, fileIsExternalReference: true)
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

      return ClipContent(type: .image, filePath: fileURL.path, fileIsExternalReference: false)
    }

    // Fallback case
    return ClipContent(type: .image, fileIsExternalReference: false)
  }

  static func createFileContent(fileURL: URL) -> ClipContent {
    // For files, we only store the reference path
    return ClipContent(type: .file, filePath: fileURL.path, fileIsExternalReference: true)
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
    return ClipContent(type: .richText, filePath: fileURL.path, fileIsExternalReference: false, richTextFormat: richTextFormat)
  }

  // Helper methods to access content
  func getText() -> String? {
    if let text = text {
      return text
    } else if let path = filePath, type == .text, !fileIsExternalReference {
      return try? String(contentsOf: URL(fileURLWithPath: path), encoding: .utf8)
    }
    return nil
  }

  func getImageData() -> Data? {
    if let path = filePath {
      // Using non-deprecated method for macOS 15
      return try? Data(contentsOf: URL(fileURLWithPath: path), options: .mappedIfSafe)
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
}
