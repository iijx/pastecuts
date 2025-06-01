//
//  ClipItemView.swift
//  pastecuts
//
//  Created by huan li on 2025/1/30.
//

import AppKit
import SwiftUI

struct ClipItemView: View {
  @Environment(\.colorScheme) var colorScheme
  @State private var clipViewModel = ClipViewModel.shared
  @State private var clipTagViewModel = ClipTagViewModel.shared

  let itemWidth = 256.0
  let item: ClipItem
  var isActive: Bool

  let onSelect: () -> Void
  let onCopy: () -> Void
  let onPaste: () -> Void
  let onPasteAsPlainText: () -> Void
  let onDelete: () -> Void
  
  // 获取描述文本
  private var itemDescription: String {
    item.displayType?.description ?? ""
  }

  // 基础操作菜单
  private var basicOperationsMenu: some View {
    Group {
      Button("复制") { onCopy() }
      Button("粘贴") { onPaste() }
    }
  }

  // 文件操作菜单
  private var fileOperationsMenu: some View {
    Group {
      if case .file = item.displayType,
         let fileURL = item.contents?.first(where: { $0.type == .file })?.getFileURL() {
        Button("复制路径") { ClipItemActions.copyPath(for: [fileURL]) }
        Button("在访达中显示") { ClipItemActions.revealInFinder([fileURL]) }
        Button("快速查看") { ClipItemActions.quickLookItem(fileURL) }
      }
    }
  }

  // 多文件操作菜单
  private var multipleFilesMenu: some View {
    Group {
      if case .files = item.displayType {
        let fileURLs = item.contents?.compactMap { $0.type == .file ? $0.getFileURL() : nil } ?? []
        if !fileURLs.isEmpty {
          Button("复制路径") { ClipItemActions.copyPath(for: fileURLs) }
          Button("在访达中显示") { ClipItemActions.revealInFinder(fileURLs) }
        }
      }
    }
  }

  // 图片操作菜单
  private var imageOperationsMenu: some View {
    Group {
      if case .image = item.displayType,
         let fileURL = item.contents?.first(where: { $0.type == .image })?.getFileURL() {
        Button("复制路径") { ClipItemActions.copyPath(for: [fileURL]) }
        Button("在访达中显示") { ClipItemActions.revealInFinder([fileURL]) }
        Button("快速查看") { ClipItemActions.quickLookItem(fileURL) }
      }
    }
  }

  // 多图片操作菜单
  private var multipleImagesMenu: some View {
    Group {
      if case .images = item.displayType {
        let imageURLs = item.contents?.compactMap { $0.type == .image ? $0.getFileURL() : nil } ?? []
        if !imageURLs.isEmpty {
          Button("复制路径") { ClipItemActions.copyPath(for: imageURLs) }
          Button("在访达中显示") { ClipItemActions.revealInFinder(imageURLs) }
        }
      }
    }
  }

  // 删除操作菜单
  private var deleteMenu: some View {
    Group {
      Divider()
      Button("删除", role: .destructive) { onDelete() }
    }
  }

  // Helper view for item description
  @ViewBuilder
  private func itemDescriptionTextView() -> some View {
    Text(itemDescription)
      .font(.system(size: 13, weight: .medium))
      .foregroundColor(Color.primary.opacity(0.9))
      .padding(.leading, 10)
      .lineLimit(1)
  }

  // Helper view for source app icon
  private var sourceAppIconView: some View {
    Group {
      if let sourceAppIcon = item.sourceAppIcon {
        Image(nsImage: sourceAppIcon)
          .resizable()
          .aspectRatio(contentMode: .fit)
          .frame(width: 20, height: 20)
          .padding(.trailing, 10)
      }
    }
  }

  // 文本内容视图
  private var textContentView: some View {
    Group {
      if let text = item.contents?.first(where: { $0.type == .text })?.getText() {
        ClipContentViews.rawTextView(text)
      } else {
        ClipContentViews.emptyView()
      }
    }
  }

  // 代码内容视图
  private var codeContentView: some View {
    Group {
      if let code = item.contents?.first(where: { $0.type == .text })?.getText() {
        ClipContentViews.codeSnippetView(code)
      } else {
        ClipContentViews.emptyView()
      }
    }
  }

  // 富文本内容视图
  private var richTextView: some View {
    Group {
      if let richText = item.contents?.first(where: { $0.type == .text }) {
        if let text = richText.getText() {
          ClipContentViews.rawTextView(text)
        } else {
          ClipContentViews.emptyView()
        }
      } else {
        ClipContentViews.emptyView()
      }
    }
  }

  // 单图片内容视图
  private var singleImageView: some View {
    Group {
// 显示图片内容的类型
// 显示所有内容类型
let contentTypes = item.contents?.map { $0.type.rawValue }.joined(separator: ", ") ?? ""
Text("内容类型: \(contentTypes)")
  .font(.system(size: 12))
  .foregroundColor(.secondary)
  .padding(.horizontal, 8)
  .padding(.vertical, 4)
  .background(Color.gray.opacity(0.1))
  .cornerRadius(4)

      if let imageContent = item.contents?.first(where: { $0.type == .image }),
         let imageData = imageContent.getImageData(),
         let nsImage = NSImage(data: imageData) {
        ClipContentViews.singleImageView(nsImage, itemWidth: itemWidth)
      } 
      else {
        if let fileContent = item.contents?.first(where: { $0.type == .file }),
           let filePath = fileContent.filePath,  
           let nsImage = NSImage(contentsOfFile: filePath) {
            Text("文件路径: \(filePath)")
          ClipContentViews.singleImageView(nsImage, itemWidth: itemWidth)
        } else {
          ClipContentViews.emptyView()
        }
      }
    }
  }

  // 多图片内容视图
  private var multipleImagesView: some View {
    Group {
      let imageContents = item.contents?.filter { $0.type == .image } ?? []
      let nsImages = imageContents.compactMap { content -> NSImage? in
        guard let imageData = content.getImageData() else { return nil }
        return NSImage(data: imageData)
      }
      if !nsImages.isEmpty {
        ClipContentViews.multipleImagesView(nsImages, count: nsImages.count, itemWidth: itemWidth)
      } else {
        ClipContentViews.emptyView()
      }
    }
  }

  // 单文件内容视图
  private var singleFileView: some View {
    Group {
      if let fileContent = item.contents?.first(where: { $0.type == .file }),
         let fileURL = fileContent.getFileURL() {
        let icon = NSWorkspace.shared.icon(forFile: fileURL.path)
        ClipContentViews.singleFileView(fileURL, icon: icon, itemWidth: itemWidth)
      } else {
        ClipContentViews.emptyView()
      }
    }
  }

  // 多文件内容视图
  private var multipleFilesView: some View {
    Group {
      let fileContents = item.contents?.filter { $0.type == .file } ?? []
      if !fileContents.isEmpty {
        let icon = NSWorkspace.shared.icon(forFile: fileContents[0].getFileURL()?.path ?? "")
        ClipContentViews.multipleFilesView(icon, count: fileContents.count, itemWidth: itemWidth)
      } else {
        ClipContentViews.emptyView()
      }
    }
  }

  // 颜色内容视图
  private var colorView: some View {
    Group {
      if let colorText = item.contents?.first?.getText() {
        HStack(spacing: 8) {
          Circle()
            .fill(Color(hex: colorText) ?? .gray)
            .frame(width: 24, height: 24)
            .overlay(
              Circle()
                .stroke(Color.primary.opacity(0.1), lineWidth: 1)
            )
          VStack(alignment: .leading, spacing: 2) {
            Text(colorText)
              .font(.system(size: 12, weight: .medium))
              .foregroundColor(.primary)
          }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.vertical, 4)
      }
    }
  }

  // 混合内容视图
  private var mixedContentView: some View {
    VStack(alignment: .leading, spacing: 8) {
      ForEach(item.contents?.prefix(3) ?? [], id: \.id) { content in
        Text(content.previewContent)
          .font(.system(size: 12))
          .foregroundColor(.secondary)
          .lineLimit(1)
      }
      if (item.contents?.count ?? 0) > 3 {
        Text("...")
          .font(.system(size: 12))
          .foregroundColor(.secondary)
      }
    }
    .frame(maxWidth: .infinity, alignment: .leading)
  }

  // 内容区域视图
  private var contentAreaView: some View {
    Group {
      switch item.displayType {
      case .text:
        textContentView
      case .code:
        codeContentView
      case .link:
        ClipContentViews.emptyView()
      case .richText:
        Text("富文本")
        // richTextView
      case .image:
        singleImageView
      case .images:
        Text("多图片")
        // multipleImagesView
      case .file:
        singleFileView
      case .files:
        multipleFilesView
      case .color:
        colorView
      case .mixed:
        Text("混合")
      case .unknown:
        Text("未知")
      case .none:
        Text("无")
      }
    }
    .padding(10)
    .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
  }

  var body: some View {
    VStack(spacing: 0) {
      // 顶部标题栏
      HStack(spacing: 8) {
        itemDescriptionTextView()
        Spacer()
        sourceAppIconView
      }
      .frame(maxWidth: .infinity, alignment: .leading)
      .frame(height: 36)
      .background(.thinMaterial)

      // 内容区域
      contentAreaView
    }
    .frame(width: itemWidth, alignment: .top)
    .background(.thickMaterial)
    .cornerRadius(10)
    .overlay(
      RoundedRectangle(cornerRadius: 9)
        .stroke(
          isActive ? Color.accentColor : Color.gray.opacity(colorScheme == .dark ? 0.2 : 0.1),
          lineWidth: isActive ? 2.5 : 1
        )
        .padding(0.5)
    )
    .padding(EdgeInsets(top: 0, leading: 16, bottom: 0, trailing: 0))
    .padding(.vertical, 0)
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
      basicOperationsMenu
      fileOperationsMenu
      multipleFilesMenu
      imageOperationsMenu
      multipleImagesMenu
      deleteMenu
    }
  }
}
