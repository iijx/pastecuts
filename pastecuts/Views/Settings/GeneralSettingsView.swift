import ServiceManagement
import SwiftUI

struct GeneralSettingsView: View {
  @AppStorage("iCloudSync") private var iCloudSync = true
  @AppStorage("showInMenuBar") private var showInMenuBar = true
  @AppStorage("soundEffects") private var soundEffects = true

  @State private var isLoginItemEnabled = false

  private let persistenceManager = PersistenceManager.shared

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
            Toggle("", isOn: $isLoginItemEnabled)
              .onChange(of: isLoginItemEnabled) { oldValue, newValue in
                toggleLoginItem(enabled: newValue)
              }
              .toggleStyle(.switch)
              .labelsHidden()
          }

          SettingRowWithDivider(title: "iCloud 同步", subtitle: iCloudSync ? "已启用" : "已停用", isLast: false) {
            Toggle("", isOn: $iCloudSync)
              .onChange(of: iCloudSync) { oldValue, newValue in
                  persistenceManager.switchStorage(iCloudSync: newValue)
              }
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
    .onAppear(perform: syncLoginItemStatus)
    .onReceive(NotificationCenter.default.publisher(for: NSApplication.didBecomeActiveNotification)) { _ in
        syncLoginItemStatus()
    }
  }

  func toggleLoginItem(enabled: Bool) {
    do {
      let helperID = "com.iijx.PastecutsHelper"
      let service = SMAppService.loginItem(identifier: helperID)
      if enabled {
        if service.status == .enabled {
          try? service.unregister()
        }
        try service.register()
      } else {
        try service.unregister()
      }
    } catch {
      print("设置登录启动失败: \(error)")
    }
  }

  private func syncLoginItemStatus() {
    let service = SMAppService.loginItem(identifier: "com.iijx.PastecutsHelper")
    isLoginItemEnabled = (service.status == .enabled)
  }
}

#if DEBUG
  struct GeneralSettingsView_Previews: PreviewProvider {
    static var previews: some View {
      GeneralSettingsView()
    }
  }
#endif
