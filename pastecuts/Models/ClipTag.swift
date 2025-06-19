//
//  ClipTag.swift
//  pastecuts
//
//  Created by huan li on 2025/1/30.
//

import Foundation
import SwiftUI
import SwiftData


@Model
final class ClipTag {
  static let DefaultTag: ClipTag = ClipTag(id: UUID(uuidString: "00000000-0000-0000-0000-000000000000")!, name: "全部", colorHex: "#007AFF") // 使用系统默认的蓝色作为默认标签颜色
  var id: UUID = UUID()
  var name: String = ""
  var colorHex: String = "#0000FF"

  var createdAt: Date? = Date()
  
  @Relationship(deleteRule: .nullify)
  var items: [ClipItem]? = []
  
  init(id: UUID = UUID(), name: String, colorHex: String = "#0000FF") {
    self.id = id
    self.name = name
    self.colorHex = colorHex
    self.createdAt = Date()
  }
  
  // Computed property for SwiftUI Color
  var color: Color {
    get {
      Color(hex: colorHex) ?? .blue
    }
    set {
      self.colorHex = newValue.toHex() ?? "#0000FF"
    }
  }
}

// Helper extension for Color to convert to/from hex
extension Color {
  func toHex() -> String? {
    let nsColor = NSColor(self)
    guard let rgbColor = nsColor.usingColorSpace(.sRGB) else { return nil }
    
    let red = Int(round(rgbColor.redComponent * 255))
    let green = Int(round(rgbColor.greenComponent * 255))
    let blue = Int(round(rgbColor.blueComponent * 255))
    
    return String(format: "#%02X%02X%02X", red, green, blue)
  }
  
  init?(hex: String) {
    var hexSanitized = hex.trimmingCharacters(in: .whitespacesAndNewlines)
    hexSanitized = hexSanitized.replacingOccurrences(of: "#", with: "")
    
    var rgb: UInt64 = 0
    
    guard Scanner(string: hexSanitized).scanHexInt64(&rgb) else { return nil }
    
    let red = Double((rgb & 0xFF0000) >> 16) / 255.0
    let green = Double((rgb & 0x00FF00) >> 8) / 255.0
    let blue = Double(rgb & 0x0000FF) / 255.0
    
    self.init(red: red, green: green, blue: blue)
  }
}
