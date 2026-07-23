import AppKit
import SwiftUI

// 剪贴板内容视图组件
struct ClipContentViews {
  
  // MARK: - Content Views
  
  @ViewBuilder
  static func rawTextView(_ text: String) -> some View {
    Text(text)
      .font(.system(size: 12.5, weight: .regular))
      .lineSpacing(2)
      .lineLimit(9)
      .foregroundColor(Color.primary.opacity(0.85))
      .frame(maxWidth: .infinity, alignment: .leading)
      .multilineTextAlignment(.leading)
  }
  
  @ViewBuilder
  static func codeSnippetView(_ code: String) -> some View {
    ScrollView {
      Text(code)
        .font(.custom("Menlo", size: 11.5))
        .lineLimit(nil) // 允许无限行
        .foregroundColor(Color.primary.opacity(0.9))
        .frame(maxWidth: .infinity, alignment: .leading)
        .multilineTextAlignment(.leading)
        .padding(10)
    }
    .background(.black.opacity(0.08), in: RoundedRectangle(cornerRadius: PastecutsTheme.compactCorner, style: .continuous))
    .frame(maxHeight: 180) // 限制最大高度，超出则滚动
  }
  
  @ViewBuilder
  static func colorView(_ colorText: String, itemWidth: CGFloat) -> some View {
    VStack(spacing: 12) {
      // 颜色预览区域
      RoundedRectangle(cornerRadius: 12)
        .fill(parseColor(from: colorText))
        .frame(width: itemWidth * 0.6, height: 80)
        .overlay(
          RoundedRectangle(cornerRadius: 12)
            .strokeBorder(Color.primary.opacity(0.1), lineWidth: 1)
        )
        .shadow(color: Color.black.opacity(0.1), radius: 4, x: 0, y: 2)
      
      // 颜色值显示
      VStack(spacing: 4) {
        Text(colorText)
          .font(.system(size: 13, weight: .medium, design: .monospaced))
          .foregroundColor(.primary)
          .padding(.horizontal, 12)
          .padding(.vertical, 6)
          .background(.thinMaterial, in: RoundedRectangle(cornerRadius: PastecutsTheme.compactCorner, style: .continuous))
        
        // 显示转换后的其他格式
        if let additionalFormats = getAdditionalColorFormats(from: colorText) {
          ForEach(additionalFormats, id: \.self) { format in
            Text(format)
              .font(.system(size: 11, design: .monospaced))
              .foregroundColor(.secondary)
          }
        }
      }
    }
    .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .center)
    .frame(minHeight: 140)
  }
  
  // 解析颜色字符串为 SwiftUI Color
  private static func parseColor(from colorText: String) -> Color {
    let trimmed = colorText.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
    
    // 处理颜色关键字
    switch trimmed {
    case "black": return .black
    case "white": return .white
    case "red": return .red
    case "green": return .green
    case "blue": return .blue
    case "yellow": return .yellow
    case "purple": return .purple
    case "orange": return .orange
    case "pink": return .pink
    case "brown": return .brown
    case "gray", "grey": return .gray
    case "cyan": return .cyan
    case "magenta": return Color(red: 1, green: 0, blue: 1)
    case "transparent": return .clear
    default: break;
    }
    
    // 处理十六进制颜色
    if trimmed.hasPrefix("#") {
      let hex = String(trimmed.dropFirst())
      return parseHexColor(hex)
    }
    
    // 处理 RGB/RGBA
    if trimmed.hasPrefix("rgb") {
      return parseRGBColor(trimmed)
    }
    
    // 处理 HSL/HSLA
    if trimmed.hasPrefix("hsl") {
      return parseHSLColor(trimmed)
    }
    
    // 默认返回灰色
    return .gray
  }
  
  // 解析十六进制颜色
  private static func parseHexColor(_ hex: String) -> Color {
    var hexSanitized = hex.trimmingCharacters(in: .whitespacesAndNewlines)
    
    // 处理 3 位十六进制
    if hexSanitized.count == 3 {
      hexSanitized = String(hexSanitized.map { "\($0)\($0)" }.joined())
    }
    
    // 处理 4 位十六进制 (RGBA)
    if hexSanitized.count == 4 {
      hexSanitized = String(hexSanitized.map { "\($0)\($0)" }.joined())
    }
    
    guard hexSanitized.count >= 6 else { return .gray }
    
    let scanner = Scanner(string: hexSanitized)
    var hexNumber: UInt64 = 0
    
    if scanner.scanHexInt64(&hexNumber) {
      if hexSanitized.count == 8 {
        // #RRGGBBAA 格式
        let r = Double((hexNumber & 0xff000000) >> 24) / 255
        let g = Double((hexNumber & 0x00ff0000) >> 16) / 255
        let b = Double((hexNumber & 0x0000ff00) >> 8) / 255
        let a = Double(hexNumber & 0x000000ff) / 255
        return Color(red: r, green: g, blue: b, opacity: a)
      } else {
        // #RRGGBB 格式
        let r = Double((hexNumber & 0xff0000) >> 16) / 255
        let g = Double((hexNumber & 0x00ff00) >> 8) / 255
        let b = Double(hexNumber & 0x0000ff) / 255
        return Color(red: r, green: g, blue: b)
      }
    }
    
    return .gray
  }
  
  // 解析 RGB 颜色
  private static func parseRGBColor(_ rgb: String) -> Color {
    let pattern = "rgba?\\(\\s*(\\d{1,3})\\s*,\\s*(\\d{1,3})\\s*,\\s*(\\d{1,3})(?:\\s*,\\s*([0-1](?:\\.\\d+)?))?\\s*\\)"
    
    if let regex = try? NSRegularExpression(pattern: pattern),
       let match = regex.firstMatch(in: rgb, range: NSRange(rgb.startIndex..., in: rgb)) {
      
      let r = Double((rgb as NSString).substring(with: match.range(at: 1))) ?? 0
      let g = Double((rgb as NSString).substring(with: match.range(at: 2))) ?? 0
      let b = Double((rgb as NSString).substring(with: match.range(at: 3))) ?? 0
      let a = match.range(at: 4).location != NSNotFound ? 
              Double((rgb as NSString).substring(with: match.range(at: 4))) ?? 1.0 : 1.0
      
      return Color(red: r/255, green: g/255, blue: b/255, opacity: a)
    }
    
    return .gray
  }
  
  // 解析 HSL 颜色
  private static func parseHSLColor(_ hsl: String) -> Color {
    // 简化实现，返回默认颜色
    // 实际项目中可以实现完整的 HSL 到 RGB 转换
    return .gray
  }
  
  // 获取其他颜色格式
  private static func getAdditionalColorFormats(from colorText: String) -> [String]? {
    let trimmed = colorText.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
    
    // 如果是十六进制，显示 RGB 格式
    if trimmed.hasPrefix("#") {
      // let color = parseColor(from: colorText)
      // 这里可以添加颜色格式转换逻辑
      return [] // 暂时返回 nil，可以后续扩展
    }
    
    return nil
  }

  @ViewBuilder
  static func singleImageView(_ nsImage: NSImage, itemWidth: CGFloat) -> some View {
    Image(nsImage: nsImage)
      .resizable()
      .scaledToFit()
      .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
      .frame(maxWidth: itemWidth - 20, maxHeight: 180, alignment: .center)
  }
  
  @ViewBuilder
  static func multipleImagesView(_ nsImages: [NSImage], count: Int, itemWidth: CGFloat) -> some View {
    ZStack {
      ForEach(0 ..< min(nsImages.count, 3), id: \.self) { index in
        Image(nsImage: nsImages[index])
          .resizable()
          .scaledToFill() // 改为 Fill 以便裁剪和堆叠
          .frame(width: (itemWidth - 40) * (1 - CGFloat(index) * 0.1),
                 height: (180 - 20) * (1 - CGFloat(index) * 0.1))
          .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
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
  static func singleFileView(_ url: URL, icon: NSImage, itemWidth: CGFloat) -> some View {
    VStack(spacing: 8) {
      Image(nsImage: icon)
        .resizable()
        .scaledToFit()
        .frame(width: itemWidth * 0.24, height: itemWidth * 0.24)
        .shadow(color: Color.black.opacity(0.16), radius: 8, x: 0, y: 4)
      VStack(alignment: .center, spacing: 2) {
        Text(url.lastPathComponent)
          .font(.system(size: 12, weight: .semibold))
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
  static func multipleFilesView(iconSystemName: String, count: Int, itemWidth: CGFloat) -> some View {
    VStack(spacing: 8) {
      Image(systemName: iconSystemName)
        .resizable()
        .scaledToFit()
        .symbolRenderingMode(.hierarchical)
        .frame(width: itemWidth * 0.3, height: itemWidth * 0.3)
      Text("\(count) 个文件")
        .font(.system(size: 13, weight: .semibold))
        .foregroundColor(Color.secondary)
    }
    .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .center)
    .frame(minHeight: 100)
  }
  
  @ViewBuilder
  static func emptyView() -> some View {
    Text("空内容")
      .font(.system(size: 13, weight: .medium))
      .foregroundColor(Color.secondary)
      .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .center)
      .frame(minHeight: 100)
  }
}
