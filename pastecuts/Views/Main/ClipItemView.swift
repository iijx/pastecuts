//
//  ClipItemView.swift
//  pastecuts
//
//  Created by huan li on 2025/1/30.
//

import AppKit
import SwiftUI
import UniformTypeIdentifiers

struct ClipItemView: View {
  @Environment(\.colorScheme) var colorScheme

  private var clipTagViewModel: ClipTagViewModel { ClipTagViewModel.shared }
  private var clipViewModel: ClipViewModel { ClipViewModel.shared }
  let itemWidth = 256.0
  let item: ClipItem

  var tags: [ClipTag] = []
  var isActive: Bool

  let onSelect: () -> Void
  let onCopy: () -> Void
  let onCopyAsPlainText: () -> Void
  let onDelete: () -> Void

  // 获取描述文本
  private var itemDescription: String {
    item.displayType?.description ?? ""
  }

  private let cancelTagUUID = UUID()
  // 基础操作菜单
  private var basicOperationsMenu: some View {
    Group {
      Button("复制") { onCopy() }
      Button("复制为纯文本") { onCopyAsPlainText() }

      // 移动到标签子菜单（单选，系统自动 ✓）
      let cancelID = Optional(cancelTagUUID)
      let tagSelection = Binding<UUID?>(
        get: { item.clipTags?.first?.id },
        set: { newValue in
          if newValue == cancelID {
            Task { await clipViewModel.clearTag(item: item) }
          } else if let id = newValue,
                    let tag = clipTagViewModel.allTags.first(where: { $0.id == id }) {
            Task { await clipViewModel.setTag(item: item, toTag: tag) }
          }
        })
      Picker("移动到", selection: tagSelection) {
        ForEach(clipTagViewModel.allTags, id: \.id) { tag in
          HStack(spacing: 8) {
            Image(nsImage: circleImage(color: NSColor(tag.color)))
            Text(tag.name)
              .font(.system(size: 13, weight: .medium))
          }
          .tag(Optional(tag.id))
        }
        Divider()
        Text("取消标签")
          .tag(cancelID)
      }
      .pickerStyle(.menu)


      Divider()
      Button("删除", role: .destructive) { onDelete() }
    }
  }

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
      if let text = item.contents?.first(where: { $0.type == .text || $0.type == .link })?.getText() {
        ClipContentViews.rawTextView(text)
      } else {
        ClipContentViews.emptyView()
      }
    }
  }

  private var colorView: some View {
    Group {
      if let colorContent = item.contents?.first(where: { $0.type == .color }),
         let colorText = colorContent.text
      {
        ClipContentViews.colorView(colorText, itemWidth: itemWidth)
      } else {
        ClipContentViews.emptyView()
      }
    }
  }

  // 单图片内容视图
  private var singleImageView: some View {
    Group {
      if let fileContent = item.contents?.first(where: { $0.type == .file || $0.type == .image }),
         let filePath = fileContent.sandboxFilePath,
         let nsImage = NSImage(contentsOfFile: filePath)
      {
        // 从沙盒中读取图片文件
        ClipContentViews.singleImageView(nsImage, itemWidth: itemWidth)
      } else {
        ClipContentViews.emptyView()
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

  @ViewBuilder // 添加 @ViewBuilder
  private var multipleFilesView: some View {
    if let files = item.contents?.filter({ $0.type == .file }), !files.isEmpty {
      // 直接使用 SF Symbol 作为多文档图标
      ClipContentViews.multipleFilesView(
        iconSystemName: "doc.on.doc",
        count: files.count,
        itemWidth: itemWidth
      )
    } else {
      ClipContentViews.emptyView()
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
        textContentView
      case .link:
        textContentView
      case .image:
        singleImageView
      case .images:
        multipleImagesView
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
    .padding(.vertical, 8)

    .onTapGesture(count: 2) {
      self.onCopy()
    }
    .background(MouseEventObserver {
      if !self.isActive {
        self.onSelect()
      }
    })
    .contextMenu {
      basicOperationsMenu
    }
  }
}

// 监听鼠标按键（左键/右键）实现即时选中
struct MouseEventObserver: NSViewRepresentable {
  let onMouseDown: () -> Void

  func makeNSView(context: Context) -> NSView {
    let view = MouseView()
    view.onMouseDown = onMouseDown
    return view
  }

  func updateNSView(_ nsView: NSView, context: Context) {}

  class MouseView: NSView {
    var onMouseDown: (() -> Void)?
    private var monitor: Any?

    override func viewDidMoveToWindow() {
      super.viewDidMoveToWindow()
      setupMonitor()
    }

    private func setupMonitor() {
      if let monitor = monitor {
        NSEvent.removeMonitor(monitor)
        self.monitor = nil
      }
      
      if window != nil {
        // 监听左键和右键按下事件
        monitor = NSEvent.addLocalMonitorForEvents(matching: [.leftMouseDown, .rightMouseDown]) { [weak self] event in
          guard let self = self else { return event }
          
          // 转换坐标并检查点击是否在视图范围内
          let location = self.convert(event.locationInWindow, from: nil)
          if self.bounds.contains(location) {
             self.onMouseDown?()
          }
          return event
        }
      }
    }
    
    deinit {
      if let monitor = monitor {
        NSEvent.removeMonitor(monitor)
      }
    }
  }
}
