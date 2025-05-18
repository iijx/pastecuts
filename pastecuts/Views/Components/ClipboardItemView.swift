//
//  ClipboardItemView.swift
//  pastecuts
//
//  Created by huan li on 2025/1/30.
//

import AppKit
import SwiftUI

struct ClipboardItemView: View {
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
  
  var body: some View {
    VStack(spacing: 0) {
      // 顶部标题栏
      HStack(spacing: 12) {
        Text(item.description)
          .padding(.leading, 12)
          .foregroundColor(.white)
          .font(.system(size: 14, weight: .medium))
        Spacer()
        if let sourceAppIcon = item.sourceAppIcon {
          Image(nsImage: sourceAppIcon)
            .resizable()
            .padding(.trailing, 8)
            .frame(width: 52, height: 44)
            .scaledToFill()
            .scaleEffect(1.4, anchor: .leading)
            .clipped()
        }
      }
      .frame(maxWidth: .infinity, alignment: .leading)
      .frame(height: 44)
      .background(
        Color("SourceAppIconRed")
          .opacity(0.92)
      )
      
      // 内容区域
      Group {
        if item.contents.count > 1 {
          multipleFilesView
        } else {
          singleItemView
        }
      }
      .padding(.horizontal, 12)
      .padding(.vertical, 16)
    }
    .frame(width: itemWidth, alignment: .top)
    .frame(maxHeight: .infinity)
    .background(Color("PasteItemBg").opacity(0.96))
    .cornerRadius(8)
    .overlay(
      RoundedRectangle(cornerRadius: 7)
        .stroke(
          isActive ?
            Color("SourceAppIconRed").opacity(0.8) :
            Color.gray.opacity(0.1),
          lineWidth: isActive ? 2 : 1
        )
        .padding(1)
    )
    .shadow(color: Color.black.opacity(0.06), radius: 4, x: 0, y: 2)
    .gesture(
      TapGesture(count: 2)
        .onEnded {
          withAnimation(.easeOut(duration: 0.2)) {
            self.onCopy()
          }
        }
    )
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
      Button("粘贴") { onPaste() }
      Button("纯文本粘贴") { onPasteAsPlainText() }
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
  
  // 多文件视图
  private var multipleFilesView: some View {
    VStack(spacing: 16) {
      let filePaths = item.contents.compactMap {
        if case let .file(url) = $0 { return url.path }
        return nil
      }
      if let folderIcon = NSWorkspace.shared.icon(forFiles: filePaths) {
        Image(nsImage: folderIcon)
          .resizable()
          .scaledToFit()
          .frame(width: itemWidth * 0.4)
      }
      Text("\(item.contents.count) 个文件")
        .font(.system(size: 13))
        .foregroundStyle(Color("PasteItemColor"))
    }
  }
  
  // 单个项目视图
  private var singleItemView: some View {
    Group {
      if item.contents.isEmpty {
        Text("空内容")
          .font(.system(size: 13))
          .foregroundStyle(Color("PasteItemColor"))
      } else {
        switch item.contents[0] {
        case let .text(text):
          Text(text)
            .font(.system(size: 13))
            .foregroundStyle(Color("PasteItemColor"))
            .lineLimit(8)
            .frame(maxWidth: .infinity, alignment: .leading)
        case let .image(data):
          if let nsImage = NSImage(data: data) {
            Image(nsImage: nsImage)
              .resizable()
              .scaledToFit()
              .frame(maxWidth: itemWidth - 24)
              .frame(maxHeight: 200)
          } else {
            Text("无法显示图片")
              .font(.system(size: 13))
              .foregroundStyle(Color("PasteItemColor"))
          }
        case let .file(url):
          HStack {
            if let icon = NSWorkspace.shared.icon(forFile: url.path) {
              Image(nsImage: icon)
                .resizable()
                .scaledToFit()
                .frame(width: 32, height: 32)
            }
            VStack(alignment: .leading) {
              Text(url.lastPathComponent)
                .font(.system(size: 13, weight: .medium))
                .foregroundStyle(Color("PasteItemColor"))
              Text(url.deletingLastPathComponent().path)
                .font(.system(size: 11))
                .foregroundStyle(Color("PasteItemColor").opacity(0.7))
                .lineLimit(1)
            }
          }
          .frame(maxWidth: .infinity, alignment: .leading)
        }
      }
    }
  }
}