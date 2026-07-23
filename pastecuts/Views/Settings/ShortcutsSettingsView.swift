import SwiftUI

struct ShortcutsSettingsView: View {
  var body: some View {
    ScrollView {
      VStack(alignment: .leading, spacing: 0) {
        Text("快捷键")
          .font(.system(size: 22, weight: .semibold))
          .padding(.bottom, 18)
          .padding(.horizontal, 20)
        
        VStack(spacing: 0) {
          SettingRowWithDivider(title: "打开主面板", isLast: false) {
            ShortcutDisplay("⌘ + Shift + C")
          }
        }
        .glassPanel(
          RoundedRectangle(cornerRadius: PastecutsTheme.cardCorner, style: .continuous),
          tintOpacity: 0.72,
          shadowRadius: 10,
          shadowY: 4
        )
        .padding(.horizontal, 20)
        
        Text("快捷键可以在系统偏好设置中自定义")
          .font(.caption)
          .foregroundStyle(.secondary)
          .padding(.top, 16)
          .padding(.horizontal, 20)
        
        Spacer()
      }
      .padding(.vertical, 20)
    }
  }
}

#if DEBUG
struct ShortcutsSettingsView_Previews: PreviewProvider {
  static var previews: some View {
    ShortcutsSettingsView()
  }
}
#endif
