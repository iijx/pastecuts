import SwiftUI

struct AboutView: View {
  var body: some View {
    VStack(spacing: 30) {
      Spacer()
      
      VStack(spacing: 20) {
        Image(systemName: "doc.on.clipboard.fill")
          .font(.system(size: 64))
          .foregroundStyle(.blue.gradient)
          .symbolRenderingMode(.hierarchical)
        
        VStack(spacing: 8) {
          Text("PasteCuts")
            .font(.title)
            .fontWeight(.semibold)
          
          Text("版本 1.0.0")
            .font(.subheadline)
            .foregroundStyle(.secondary)
        }
        
        Text("智能剪贴板管理工具")
          .font(.body)
          .foregroundStyle(.secondary)
      }
      
      VStack(spacing: 12) {
        Button("检查更新") {
          // 检查更新逻辑
        }
        .buttonStyle(.borderedProminent)
        
        Button("反馈问题") {
          // 打开反馈页面
        }
        .buttonStyle(.bordered)
      }
      
      Spacer()
    }
    .padding(30)
  }
}

#if DEBUG
struct AboutView_Previews: PreviewProvider {
  static var previews: some View {
    AboutView()
  }
}
#endif