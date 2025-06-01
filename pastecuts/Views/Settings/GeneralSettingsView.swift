import SwiftUI

struct GeneralSettingsView: View {
  @AppStorage("openOnLogin") private var openOnLogin = false
  @AppStorage("runInBackground") private var runInBackground = true
  @AppStorage("iCloudSync") private var iCloudSync = true
  @AppStorage("showInMenuBar") private var showInMenuBar = true
  @AppStorage("soundEffects") private var soundEffects = true

  var body: some View {
    ScrollView {
      VStack(alignment: .leading, spacing: 0) {
        Text("通用")
          .font(.title2)
          .fontWeight(.semibold)
          .padding(.bottom, 20)
          .padding(.horizontal, 16)

        VStack(spacing: 0) {
          SettingRowWithDivider(title: "登录时打开", isLast: false) {
            Toggle("", isOn: $openOnLogin)
              .toggleStyle(.switch)
              .labelsHidden()
          }

          SettingRowWithDivider(title: "后台运行", isLast: false) {
            Toggle("", isOn: $runInBackground)
              .toggleStyle(.switch)
              .labelsHidden()
          }

          SettingRowWithDivider(title: "iCloud 同步", subtitle: "已同步 现在", isLast: false) {
            Toggle("", isOn: $iCloudSync)
              .toggleStyle(.switch)
              .labelsHidden()
          }

          SettingRowWithDivider(title: "显示在菜单栏上", isLast: false) {
            Toggle("", isOn: $showInMenuBar)
              .toggleStyle(.switch)
              .labelsHidden()
          }

          SettingRowWithDivider(title: "音效", isLast: true) {
            Toggle("", isOn: $soundEffects)
              .toggleStyle(.switch)
              .labelsHidden()
          }
        }
        .overlay(
          RoundedRectangle(cornerRadius: 8)
            .stroke(Color(NSColor.separatorColor), lineWidth: 1)
        )
        .cornerRadius(8)
        .padding(.horizontal, 16)

        Spacer()
      }
    }
  }
}

#if DEBUG
  struct GeneralSettingsView_Previews: PreviewProvider {
    static var previews: some View {
      GeneralSettingsView()
    }
  }
#endif
