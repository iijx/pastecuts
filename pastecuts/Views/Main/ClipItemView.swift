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
      Button("复制为纯文本") { copyAsPlainText() }

      // 移动到标签子菜单
      Menu("移动到") {
        // moveToTagMenu
      }

      Divider()
      Button("删除", role: .destructive) { onDelete() }
    }
  }

  // // 移动到标签的子菜单
  // private var moveToTagMenu: some View {
  //   Group {
  //     // 取消标签选项
  //     if let clipTags = item.clipTags, !clipTags.isEmpty {
  //       Button("取消标签") {
  //         // removeAllTags()
  //       }
  //       Divider()
  //     }

  //     // 显示所有可用标签
  //     ForEach(availableTags, id: \.id) { tag in
  //       Button(tag.name) {
  //         // clipViewModel.moveItem(withId: item.id, toTag: tag)
  //       }
  //     }
  //   }
  // }

  // 文件操作菜单
  private var fileOperationsMenu: some View {
    Group {
      if case .file = item.displayType,
         let fileURL = item.contents?.first(where: { $0.type == .file })?.getFileURL()
      {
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
         let fileURL = item.contents?.first(where: { $0.type == .image })?.getFileURL()
      {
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
         let nsImage = NSImage(data: imageData)
      {
        ClipContentViews.singleImageView(nsImage, itemWidth: itemWidth)
      } else {
        if let fileContent = item.contents?.first(where: { $0.type == .file }),
           let filePath = fileContent.filePath,
           let nsImage = NSImage(contentsOfFile: filePath)
        {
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
         let fileURL = fileContent.getFileURL()
      {
        let icon = NSWorkspace.shared.icon(forFile: fileURL.path)
        ClipContentViews.singleFileView(fileURL, icon: icon, itemWidth: itemWidth)
      } else {
        ClipContentViews.emptyView()
      }
    }
  }

  // 内容区域视图
  @ViewBuilder
  private var contentAreaView: some View {
    Group {
      switch item.displayType {
      case .text:
        textContentView
      case .code:
        ClipContentViews.emptyView()
      case .link:
        ClipContentViews.emptyView()
      case .image:
        singleImageView
      case .images:
        Text("多图片")
      case .file:
        singleFileView
      case .files:
        // multipleFilesView
        Text("多文件")
      case .color:
        Text("color")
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
    .simultaneousGesture(
      TapGesture(count: 2)
        .onEnded {
          // 双击复制功能
          self.onCopy()
          // 显示全局Toast提示
          ToastManager.shared.showToast(message: "已复制到剪贴板")
        }
    )
    .contextMenu {
      // LazyVStack {
        basicOperationsMenu
        // if shouldShowFileOperations {
        //   fileOperationsMenu
        // }
        // if shouldShowImageOperations {
        //   imageOperationsMenu
        // }
      // }
    }
  }

  // 计算可用的标签（排除已经添加的标签）
  // private var availableTags: [ClipTag] {
  //   let currentTagIds = Set(item.clipTags?.map { $0.id } ?? [])
  //   return clipTagViewModel.allTags.filter { !currentTagIds.contains($0.id) }
  // }

  // // 添加复制为纯文本方法
  private func copyAsPlainText() {
    guard let contents = item.contents, !contents.isEmpty else {
      ToastManager.shared.showToast(message: "无内容可复制")
      return
    }

    let pasteboard = NSPasteboard.general
    pasteboard.clearContents()

    // 提取纯文本内容
    var plainTextContent = ""
    for content in contents {
      if let text = content.getText() {
        if !plainTextContent.isEmpty {
          plainTextContent += "\n"
        }
        plainTextContent += text
      }
    }

    if !plainTextContent.isEmpty {
      pasteboard.setString(plainTextContent, forType: .string)
      ToastManager.shared.showToast(message: "已复制为纯文本")
    } else {
      ToastManager.shared.showToast(message: "无文本内容可复制")
    }
  }
}
