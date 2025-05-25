
import SwiftUI

// 分类枚举 - 移动到这里以便全局访问
enum ClipType {
  case all, text, image, link, color, file
}

class ClipTypeViewModel: ObservableObject {
  static let shared = ClipTypeViewModel()
    
  // 添加选中的文件类型
  @Published var selectedClipType: ClipType = .all
}
