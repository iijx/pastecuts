import AppKit
import SwiftUI

/// 创建指定颜色的小圆点 `NSImage`，用于 macOS `NSMenu` 图标无法直接着色的场景。
/// - Parameter color: 目标颜色
/// - Returns: 14×14 的 `NSImage`，在暗/亮色模式下均正常显示。
func circleImage(color: NSColor) -> NSImage {
  let size = NSSize(width: 10, height: 10)
  let image = NSImage(size: size)
  image.lockFocus()
  defer { image.unlockFocus() }

  let rect = NSRect(origin: .zero, size: size)
  color.setFill()
  let path = NSBezierPath(ovalIn: rect)
  path.fill()

  return image
}
