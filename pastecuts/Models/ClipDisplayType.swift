import AppKit
import SwiftUI

// 内容类型枚举和相关辅助函数
enum ClipDisplayType: String, Codable, CaseIterable, Equatable {
  case text
  case code
  case color
  case image
  case link
  case images
  case file
  case files
  case mixed
  case unknown

  var id: String {
    return self.rawValue
  }

  var description: String {
    switch self {
    case .text: return "文本"
    case .code: return "代码"
    case .color: return "颜色"
    case .link: return "链接"
    case .image: return "图片"
    case .images: return "多图片"
    case .file: return "文件"
    case .files: return "多文件"
    case .mixed: return "混合"
    case .unknown: return "未知"
    }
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

  // 从剪贴板项目内容确定显示类型
  static func determineType(from item: ClipItem) -> ClipDisplayType {
    guard let contents = item.contents, !contents.isEmpty else {
      return .unknown
    }

    if contents.count == 1 {
      let firstContent: ClipContent = contents[0]
      switch firstContent.type {
      case .text:
        return firstContent.isLikelyCode ? .code : .text
      case .color:
        return .color
      case .image:
        return .image
      case .file:
        return .file
      case .richText:
        return .text
      case .link:
        return .link
      }
    } else {
      print("contents.count > 1", contents.count, contents.map { $0.type })
      
      

      // 1. 只要有文件，就展示文件：检查文本内容是否是文件路径
      let fileContents = contents.filter { $0.type == .file }
      // let textContents = contents.filter { $0.type == .text }
      // let imageContents = contents.filter { $0.type == .image }
      if (fileContents.count >= 1) {
        if (fileContents.count > 1) {
          return .files
        } else {
          let isSingleImage = isImageFile(url: URL(fileURLWithPath: fileContents[0].filePath ?? ""))          // let isSingleImage = isImageFile(url: URL(fileURLWithPath: fileContents[0].filePath ?? ""))
          return isSingleImage ? .image : .file
        }
        
        // // 过滤掉文本内容是文件路径的情况（compactMap 会自动过滤 nil）
        // let filePathArr: [String] = fileContents.compactMap { $0.filePath }
        // let nonFilePathTexts = textContents.filter { textContent in
        //   guard let text = textContent.getText() else { return true }
        //   // 检查文本是否是任何文件路径的结尾
        //   return !filePathArr.contains { $0.hasSuffix(text) }
        // }
        // print("nonFilePathTexts", nonFilePathTexts.count, nonFilePathTexts.map { $0.getText() })
        // // 1. 如果过滤后还有文本内容，说明是混合内容
        // if !nonFilePathTexts.isEmpty {
        //   return .mixed
        // }

        // // 2. 如果图片数量大于文件数量，说明不可能是系统文件图，是混合内容
        // if (imageContents.count > fileContents.count) {
        //   return.mixed
        // }
        
        // // 3. 现在能确定：1 文本已确定为空，2 图片数少于文件数量
        // // 3.1 如果文件数量大于1，说明是多文件
        // if (fileContents.count > 1) {
        //   return.files
        // }
        // // 3.2 如果文件数量等于1，说明是单文件，需要进一步判断是否是图片
        
        // let isSingleImage = isImageFile(url: URL(fileURLWithPath: fileContents[0].filePath ?? ""))
        
        // return isSingleImage ?.image : .file;
      }

      // 2. 判断是否为颜色，只要有颜色就认为是颜色
      let colorContents = contents.filter { $0.type == .color }
      if !colorContents.isEmpty {
        return .color
      }

      // 富文本：后面再说，目前 UI 视图不展示富文本，可能当图片/文本
      // let hasRichText = contents.contains { $0.type == .richText }
      // print("hasRichText", hasRichText)
      // if hasRichText {
      //   return .richText
      // }
      
      // 其他情况继续使用原有的多内容判断逻辑
      // let allImages = contents.allSatisfy { $0.type == .image }
      // print("allImages", allImages)
      // if allImages {
      //   return .images
      // }
      
      // 图片
      let hasImage = contents.contains { $0.type == .image }
      print("hasImage", hasImage)
      if hasImage {
        return .images
      }

      // 文本: 富文本先当文本处理
      let hasRichText = contents.contains { $0.type == .richText }
      let hasText = contents.contains { $0.type == .text }
      print("hasRichText or hasText", hasRichText, hasText)
      if hasRichText || hasText {
        if contents.contains(where: { $0.type == .text && $0.isLikelyCode }) {
          return .code
        }
        return .text
      }
      
      // If not all images or all files, consider it mixed
      print("all mixed")
      return .mixed
    }
  }
}
