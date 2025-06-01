import SwiftUI

struct ShortcutsSettingsView: View {
  var body: some View {
    ScrollView {
      VStack(alignment: .leading, spacing: 0) {
        Text("快捷键")
          .font(.title2)
          .fontWeight(.semibold)
          .padding(.bottom, 20)
          .padding(.horizontal, 16)
        
        VStack(spacing: 0) {
          SettingRowWithDivider(title: "打开主面板", isLast: false) {
            ShortcutDisplay("⌘ + Shift + V")
          }
          
          SettingRowWithDivider(title: "快速粘贴", isLast: false) {
            ShortcutDisplay("⌘ + V")
          }
          
          SettingRowWithDivider(title: "清空剪贴板", isLast: true) {
            ShortcutDisplay("⌘ + Shift + C")
          }
        }
        .overlay(
          RoundedRectangle(cornerRadius: 8)
            .stroke(Color.gray.opacity(0.2), lineWidth: 1)
        )
        .padding(.horizontal, 16)
        
        Text("快捷键可以在系统偏好设置中自定义")
          .font(.caption)
          .foregroundStyle(.secondary)
          .padding(.top, 16)
          .padding(.horizontal, 16)
        
        Spacer()
      }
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