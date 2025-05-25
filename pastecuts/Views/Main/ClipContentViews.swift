import AppKit
import SwiftUI

// 剪贴板内容视图组件
struct ClipContentViews {
  
  // MARK: - Content Views
  
  @ViewBuilder
  static func rawTextView(_ text: String) -> some View {
    Text(text)
      .font(.system(size: 12))
      .lineLimit(8)
      .foregroundColor(Color.primary.opacity(0.85))
      .frame(maxWidth: .infinity, alignment: .leading)
      .multilineTextAlignment(.leading)
  }
  
  @ViewBuilder
  static func codeSnippetView(_ code: String) -> some View {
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
  static func singleImageView(_ nsImage: NSImage, itemWidth: CGFloat) -> some View {
    Image(nsImage: nsImage)
      .resizable()
      .scaledToFit()
      .cornerRadius(6)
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
  static func singleFileView(_ url: URL, icon: NSImage, itemWidth: CGFloat) -> some View {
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
  static func multipleFilesView(_ icon: NSImage, count: Int, itemWidth: CGFloat) -> some View {
    VStack(spacing: 8) {
      Image(nsImage: icon)
        .resizable()
        .scaledToFit()
        .frame(width: itemWidth * 0.3, height: itemWidth * 0.3)
      Text("\\(count) 个文件")
        .font(.subheadline)
        .foregroundColor(Color.secondary)
    }
    .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .center)
    .frame(minHeight: 100)
  }
  
  @ViewBuilder
  static func emptyView() -> some View {
    Text("空内容")
      .font(.callout)
      .foregroundColor(Color.secondary)
      .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .center)
      .frame(minHeight: 100)
  }
}
