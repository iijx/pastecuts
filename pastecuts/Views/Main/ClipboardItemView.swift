//
//  ClipboardItemView.swift
//  pastecuts
//
//  Created by huan li on 2025/1/30.
//

import AppKit
import SwiftUI

struct ClipboardItemView: View {
  @Environment(\.colorScheme) var colorScheme
  @ObservedObject private var clipboardViewModel = ClipboardViewModel.shared
  @ObservedObject private var tagViewModel = TagViewModel.shared

  let itemWidth = 256.0
  let item: ClipboardItem
  var isActive: Bool

  let onSelect: () -> Void
  let onCopy: () -> Void
  let onPaste: () -> Void
  let onPasteAsPlainText: () -> Void
  let onDelete: () -> Void

  // 新的内容类型枚举
  enum DisplayContentType {
    case rawText(String)
    case codeSnippet(String)
    case singleImage(NSImage)
    case multipleImages([NSImage], count: Int)
    case singleFile(URL, icon: NSImage)
    case multipleFiles(icon: NSImage, count: Int)
    case empty
  }

  // 计算显示内容类型
  var displayContentType: DisplayContentType {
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
  private func isImageFile(_ url: URL) -> Bool {
    let imageExtensions = ["jpg", "jpeg", "png", "gif", "bmp", "tiff", "webp", "heic", "heif"]
    return imageExtensions.contains(url.pathExtension.lowercased())
  }

  // 辅助函数：简单判断是否为代码
  private func isLikelyCode(_ text: String) -> Bool {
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

  // 描述文本
  var itemDescription: String {
    switch displayContentType {
    case .rawText: return "文本"
    case .codeSnippet: return "代码片段"
    case .singleImage: return "图片"
    case let .multipleImages(_, count): return "\(count) 张图片"
    case let .singleFile(url, _): return url.lastPathComponent
    case let .multipleFiles(_, count): return "\(count) 个文件"
    case .empty: return "空内容"
    }
  }

  var body: some View {
      VStack(spacing: 0) {
        // 顶部标题栏
        HStack(spacing: 8) { // 减小间距
          Text(itemDescription) // 使用新的描述
            .font(.system(size: 13, weight: .medium)) // 调整字体
            .foregroundColor(Color.primary.opacity(0.9))
            .padding(.leading, 10)
            .lineLimit(1)
          Spacer()
          if let sourceAppIcon = item.sourceAppIcon {
            Image(nsImage: sourceAppIcon)
              .resizable()
              .aspectRatio(contentMode: .fit)
              .frame(width: 20, height: 20) // 调整图标大小
              .padding(.trailing, 10)
          }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .frame(height: 36) // 调整高度
        .background(.thinMaterial) // 使用 Material 背景

        // 内容区域
        Group {
          switch displayContentType {
          case let .rawText(text):
            rawTextView(text)
          case let .codeSnippet(code):
            codeSnippetView(code)
          case let .singleImage(nsImage):
            singleImageView(nsImage)
          case let .multipleImages(nsImages, count):
            multipleImagesView(nsImages, count: count)
          case let .singleFile(url, icon):
            singleFileView(url, icon: icon)
          case let .multipleFiles(icon, count):
            multipleFilesView(icon, count: count)
          case .empty:
            emptyView()
          }
        }
        .padding(10) // 统一内边距
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
      }
      .frame(width: itemWidth, alignment: .top)
      .background(.thickMaterial) // 主背景使用厚一点的 Material
      .cornerRadius(10) // 调整圆角
      .overlay(
        RoundedRectangle(cornerRadius: 9) // 匹配圆角
          .stroke(
            isActive ? Color.accentColor : Color.gray.opacity(colorScheme == .dark ? 0.2 : 0.1),
            lineWidth: isActive ? 2.5 : 1 // 调整边框宽度
          )
          .padding(0.5) // 确保边框在内部
      )
      .padding(EdgeInsets(top: 0, leading: 16, bottom: 0, trailing: 0))
      .padding(.vertical, 0) // 统一垂直内边距
        .simultaneousGesture(
          TapGesture(count: 1)
            .onEnded {
              withAnimation(.easeOut(duration: 0.2)) {
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.05) {
                  self.onSelect()
                }
              }
            }
        )
        .contextMenu {
          Button("复制") { onCopy() } // 新增复制选项
          Button("粘贴") { onPaste() }
          // Button("纯文本粘贴") { onPasteAsPlainText() }

          // 根据内容类型动态添加菜单项
          if case let .singleFile(url, _) = displayContentType {
            Button("复制路径") { copyPath(for: [url]) }
            Button("在访达中显示") { revealInFinder([url]) }
            Button("快速查看") { quickLookItem(url) }
          } else if case .multipleFiles = displayContentType { // 修改点：将 count 替换为 _
            let fileURLs = item.contents.compactMap { content -> URL? in
              if case let .file(url) = content { return url }
              return nil
            }
            if !fileURLs.isEmpty {
              Button("复制路径") { copyPath(for: fileURLs) }
              Button("在访达中显示") { revealInFinder(fileURLs) }
            }
          } else if case .singleImage = displayContentType, let fileURL = item.contents.compactMap({ content -> URL? in if case let .file(url) = content, isImageFile(url) { return url } else { return nil }}).first {
            Button("复制路径") { copyPath(for: [fileURL]) }
            Button("在访达中显示") { revealInFinder([fileURL]) }
            Button("快速查看") { quickLookItem(fileURL) }
          } else if case .multipleImages = displayContentType {
            let imageURLs = item.contents.compactMap { content -> URL? in if case let .file(url) = content, isImageFile(url) { return url } else { return nil }}
            if !imageURLs.isEmpty {
              Button("复制路径") { copyPath(for: imageURLs) }
              Button("在访达中显示") { revealInFinder(imageURLs) }
            }
          }

          if tagViewModel.tags.count > 1 {
            Menu("移动到") {
              ForEach(tagViewModel.tags.filter { $0.name != "全部" }) { tag in
                Button(tag.name) {
                  clipboardViewModel.moveItem(withId: item.id, toTag: tag.id)
                }
              }
            }
          }
          Divider()
          Button("删除", role: .destructive) { onDelete() }
        }
    }

  // MARK: - Content Views

  @ViewBuilder
  private func rawTextView(_ text: String) -> some View {
    Text(text)
      .font(.system(size: 12))
      .lineLimit(8)
      .foregroundColor(Color.primary.opacity(0.85))
      .frame(maxWidth: .infinity, alignment: .leading)
      .multilineTextAlignment(.leading)
  }

  @ViewBuilder
  private func codeSnippetView(_ code: String) -> some View {
    ScrollView {
      Text(code)
        .font(.custom("Menlo", size: 11.5)) // 等宽字体
        .lineLimit(nil) // 允许无限行
        .foregroundColor(Color.primary.opacity(0.9))
        .frame(maxWidth: .infinity, alignment: .leading)
        .multilineTextAlignment(.leading)
        .padding(EdgeInsets(top: 0, leading: 0, bottom: 5, trailing: 0)) // 底部留一点空间给滚动条
    }
    .frame(maxHeight: 180) // 限制最大高度，超出则滚动
  }

  @ViewBuilder
  private func singleImageView(_ nsImage: NSImage) -> some View {
    Image(nsImage: nsImage)
      .resizable()
      .scaledToFit()
      .cornerRadius(6)
      .frame(maxWidth: itemWidth - 20, maxHeight: 180, alignment: .center)
  }

  @ViewBuilder
  private func multipleImagesView(_ nsImages: [NSImage], count: Int) -> some View {
    ZStack {
      ForEach(0 ..< min(nsImages.count, 3), id: \.self) { index in
        Image(nsImage: nsImages[index])
          .resizable()
          .scaledToFill() // 改为 Fill 以便裁剪和堆叠
          .frame(width: (itemWidth - 40) * (1 - CGFloat(index) * 0.1),
                 height: (180 - 20) * (1 - CGFloat(index) * 0.1))
          .cornerRadius(6)
          .shadow(color: Color.black.opacity(0.2), radius: 3, x: 0, y: 2)
          .offset(x: CGFloat(index) * 10, y: CGFloat(index) * 10) // 堆叠效果
      }
      if count > 3 {
        Text("+\(count - 3)")
          .font(.title2.bold())
          .foregroundColor(.white)
          .padding(8)
          .background(Color.black.opacity(0.6))
          .clipShape(Circle())
          .offset(x: CGFloat(min(nsImages.count, 3)) * 10 + 20,
                  y: CGFloat(min(nsImages.count, 3)) * 10 + 20)
      }
    }
    .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .center)
    .frame(minHeight: 100)
  }

  @ViewBuilder
  private func singleFileView(_ url: URL, icon: NSImage) -> some View {
    VStack(spacing: 8) {
      Image(nsImage: icon)
        .resizable()
        .scaledToFit()
        .frame(width: itemWidth * 0.25, height: itemWidth * 0.25)
      VStack(alignment: .center, spacing: 2) {
        Text(url.lastPathComponent)
          .font(.system(size: 12, weight: .medium))
          .foregroundColor(Color.primary)
          .lineLimit(2)
          .multilineTextAlignment(.center)
        Text(url.deletingLastPathComponent().path)
          .font(.caption)
          .foregroundColor(Color.secondary)
          .lineLimit(1)
          .truncationMode(.middle)
      }
      .padding(.horizontal, 4)
    }
    .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .center)
    .frame(minHeight: 100)
  }

  @ViewBuilder
  private func multipleFilesView(_ icon: NSImage, count: Int) -> some View {
    VStack(spacing: 8) {
      Image(nsImage: icon)
        .resizable()
        .scaledToFit()
        .frame(width: itemWidth * 0.3, height: itemWidth * 0.3)
      Text("\(count) 个文件")
        .font(.subheadline)
        .foregroundColor(Color.secondary)
    }
    .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .center)
    .frame(minHeight: 100)
  }

  @ViewBuilder
  private func emptyView() -> some View {
    Text("空内容")
      .font(.callout)
      .foregroundColor(Color.secondary)
      .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .center)
      .frame(minHeight: 100)
  }

  // MARK: - Context Menu Helper Functions

  private func copyPath(for urls: [URL]) {
    let paths = urls.map { $0.path }.joined(separator: "\n")
    NSPasteboard.general.clearContents()
    NSPasteboard.general.setString(paths, forType: .string)
    ToastManager.shared.showToast(message: "路径已复制")
  }

  private func revealInFinder(_ urls: [URL]) {
    NSWorkspace.shared.activateFileViewerSelecting(urls)
  }

  private func quickLookItem(_ url: URL) {
    // 为了使用 QLPreviewPanel，我们需要一个 PanelController
    // 这通常在 AppKit 应用中更容易管理。在 SwiftUI 中，可能需要一些桥接。
    // 一个简单的方式是尝试打开它，如果系统有关联的 QuickLook 行为
    // NSWorkspace.shared.open(url)
    // 更健壮的方式是使用 QuickLookPreview，但这需要更多设置
    // 这里暂时用一个占位符或简单打开
    ClipboardService.shared.quickLookItem(url: url)
    print("Quick Look: \(url.path)")
    ToastManager.shared.showToast(message: "正在准备快速预览...")
  }
}
