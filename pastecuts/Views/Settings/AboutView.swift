import SwiftUI
import AppKit

struct AboutView: View {
  var body: some View {
    VStack(spacing: 30) {
      Spacer()
      
      VStack(spacing: 20) {
        Image("AppIcon256")
          .font(.system(size: 64))
          .foregroundStyle(.blue.gradient)
          .symbolRenderingMode(.hierarchical)
        
        VStack(spacing: 8) {
          Text("PasteCuts")
            .font(.title)
            .fontWeight(.semibold)
          
          Text("版本 \(Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "1.0.0")")
            .font(.subheadline)
            .foregroundStyle(.secondary)
        }
        
        Text("智能剪贴板管理工具")
          .font(.body)
          .foregroundStyle(.secondary)
      }
      
      VStack(spacing: 12) {
        
        Button("反馈问题") {
          let email = "iijx@icloud.com"
          let subject = "PasteCuts Feedback"
          if let url = URL(string: "mailto:\(email)?subject=\(subject.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) ?? "")") {
            NSWorkspace.shared.open(url)
          }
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