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
  @ObservedObject private var clipViewModel = ClipViewModel.shared
  @ObservedObject private var clipTagViewModel = ClipTagViewModel.shared

  let itemWidth = 256.0
  let item: ClipItem
  var isActive: Bool

  let onSelect: () -> Void
  let onCopy: () -> Void
  let onPaste: () -> Void
  let onPasteAsPlainText: () -> Void
  let onDelete: () -> Void
  
  // 获取显示内容类型
  private var displayContentType: ClipDisplayContentType {
    ClipDisplayContentType.determineType(from: item)
  }
  
  // 获取描述文本
  private var itemDescription: String {
    displayContentType.description
  }

  var body: some View {
      VStack(spacing: 0) {
        // 顶部标题栏
        HStack(spacing: 8) {
          Text(itemDescription)
            .font(.system(size: 13, weight: .medium))
            .foregroundColor(Color.primary.opacity(0.9))
            .padding(.leading, 10)
            .lineLimit(1)
          Spacer()
          if let sourceAppIcon = item.sourceAppIcon {
            Image(nsImage: sourceAppIcon)
              .resizable()
              .aspectRatio(contentMode: .fit)
              .frame(width: 20, height: 20)
              .padding(.trailing, 10)
          }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .frame(height: 36)
        .background(.thinMaterial)

        // 内容区域
        // Group {
        //   switch displayContentType {
        //   case let .rawText(text):
        //     ClipContentViews.rawTextView(text)
        //   case let .codeSnippet(code):
        //     ClipContentViews.codeSnippetView(code)
        //   case let .singleImage(nsImage):
        //     ClipContentViews.singleImageView(nsImage, itemWidth: itemWidth)
        //   case let .multipleImages(nsImages, count):
        //     ClipContentViews.multipleImagesView(nsImages, count: count, itemWidth: itemWidth)
        //   case let .singleFile(url, icon):
        //     ClipContentViews.singleFileView(url, icon: icon, itemWidth: itemWidth)
        //   case let .multipleFiles(icon, count):
        //     ClipContentViews.multipleFilesView(icon, count: count, itemWidth: itemWidth)
        //   case .empty:
        //     ClipContentViews.emptyView()
        //   }
        // }
        // .padding(10)
        // .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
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
        Button("复制") { onCopy() }
        Button("粘贴") { onPaste() }
        
        // 根据内容类型动态添加菜单项
        if case let .singleFile(url, _) = displayContentType {
          Button("复制路径") { ClipItemActions.copyPath(for: [url]) }
          Button("在访达中显示") { ClipItemActions.revealInFinder([url]) }
          Button("快速查看") { ClipItemActions.quickLookItem(url) }
        } else if case .multipleFiles = displayContentType {
          let fileURLs = ClipItemActions.getFileURLs(from: item)
          if !fileURLs.isEmpty {
            Button("复制路径") { ClipItemActions.copyPath(for: fileURLs) }
            Button("在访达中显示") { ClipItemActions.revealInFinder(fileURLs) }
          }
        } else if case .singleImage = displayContentType {
          if let fileURL = ClipItemActions.getImageFileURLs(from: item).first {
            Button("复制路径") { ClipItemActions.copyPath(for: [fileURL]) }
            Button("在访达中显示") { ClipItemActions.revealInFinder([fileURL]) }
            Button("快速查看") { ClipItemActions.quickLookItem(fileURL) }
          }
        } else if case .multipleImages = displayContentType {
          let imageURLs = ClipItemActions.getImageFileURLs(from: item)
          if !imageURLs.isEmpty {
            Button("复制路径") { ClipItemActions.copyPath(for: imageURLs) }
            Button("在访达中显示") { ClipItemActions.revealInFinder(imageURLs) }
          }
        }

        if clipTagViewModel.clipTags.count > 1 {
          Menu("移动到") {
            ForEach(clipTagViewModel.clipTags.filter { $0.name != "全部" }) { clipTag in
              Button(clipTag.name) {
                clipViewModel.moveItem(withId: item.id, toTag: clipTag.id)
              }
            }
          }
        }
        Divider()
        Button("删除", role: .destructive) { onDelete() }
      }
  }


}
