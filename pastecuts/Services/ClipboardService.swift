//
//  ClipboardService.swift
//  pastecuts
//
//  Created by huan li on 2025/1/30.
//

import AppKit
import Foundation
import Combine

class ClipboardService {
  private let pasteboard = NSPasteboard.general
  private var lastChangeCount: Int
  private var timer: Timer?
  
  private let newItemSubject = PassthroughSubject<ClipboardItem, Never>()
  var newItemPublisher: AnyPublisher<ClipboardItem, Never> {
    return newItemSubject.eraseToAnyPublisher()
  }
  
  init() {
    self.lastChangeCount = pasteboard.changeCount
  }
  
  func startMonitoring() {
    stopMonitoring()
    
    // 立即检查一次剪贴板
    checkClipboard()
    
    // 设置定时器定期检查剪贴板
    timer = Timer.scheduledTimer(withTimeInterval: 0.5, repeats: true) { [weak self] _ in
      self?.checkClipboard()
    }
  }
  
  func stopMonitoring() {
    timer?.invalidate()
    timer = nil
  }
  
  private func checkClipboard() {
    let currentChangeCount = pasteboard.changeCount
    guard currentChangeCount != lastChangeCount else { return }
    
    lastChangeCount = currentChangeCount
    
    // 获取当前活动应用
    let sourceApp = NSWorkspace.shared.frontmostApplication
    let bundleId = sourceApp?.bundleIdentifier
    
    if let clipboardItem = readFromPasteboard(sourceAppBundleId: bundleId) {
      newItemSubject.send(clipboardItem)
    }
  }
  
  private func readFromPasteboard(sourceAppBundleId: String?) -> ClipboardItem? {
    var contents: [ClipboardContent] = []
    
    // 检查是否有文件路径
    if let fileURLs = pasteboard.readObjects(forClasses: [NSURL.self]) as? [URL], !fileURLs.isEmpty {
      for url in fileURLs {
        if url.isFileURL {
          contents.append(.file(url))
        }
      }
    }
    // 检查是否有图片
    else if let images = pasteboard.readObjects(forClasses: [NSImage.self]) as? [NSImage], !images.isEmpty,
            let tiffData = images.first?.tiffRepresentation {
      contents.append(.image(tiffData))
    }
    // 检查是否有文本
    else if let string = pasteboard.string(forType: .string), !string.isEmpty {
      contents.append(.text(string))
    }
    
    // 如果没有内容，返回nil
    if contents.isEmpty {
      return nil
    }
    
    return ClipboardItem(
      id: UUID(),
      contents: contents,
      createdAt: Date(),
      sourceAppBundleIdentifier: sourceAppBundleId,
      tagIds: [TagViewModel.shared.allItemsTag.id]
    )
  }
}