import SwiftUI
import AppKit

struct AboutView: View {
  @Environment(\.colorScheme) private var colorScheme

  var body: some View {
    VStack(spacing: 30) {
      Spacer()
      
      VStack(spacing: 20) {
        Image("AppIcon256")
          .resizable()
          .scaledToFit()
          .frame(width: 76, height: 76)
          .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
          .shadow(color: PastecutsTheme.shadow(colorScheme), radius: 18, x: 0, y: 8)
          .foregroundStyle(.blue.gradient)
          .symbolRenderingMode(.hierarchical)
        
        VStack(spacing: 8) {
          Text("PasteCuts")
            .font(.system(size: 26, weight: .semibold))
          
          Text("版本 \(Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "1.0.0")")
            .font(.subheadline)
            .foregroundStyle(.secondary)
        }
        
        Text("智能剪贴板管理工具")
          .font(.system(size: 14, weight: .medium))
          .foregroundStyle(.secondary)
      }
      .padding(28)
      .frame(maxWidth: 320)
      .glassPanel(
        RoundedRectangle(cornerRadius: PastecutsTheme.panelCorner, style: .continuous),
        tintOpacity: 0.78,
        shadowRadius: 14,
        shadowY: 6
      )
      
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
