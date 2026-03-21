import Observation
import SwiftUI
import AppKit

struct MenuBarView: View {
  @Environment(\.openWindow) private var openWindow
  
  var body: some View {
    VStack(spacing: 8) {
      // 设置
      Button(action: {
        // 打开设置窗口
        openWindow(id: "appPreferencesWindow")
        // 激活应用程序，使设置窗口显示在最前面
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.1) {
          NSApp.activate(ignoringOtherApps: true)
        }
      }) {
        HStack {
          Image(systemName: "gear")
          Text("设置")
          Spacer()
          Text("⌘ ,").font(.system(size: 12)).foregroundColor(.secondary)
        }
        .padding(.horizontal, 12)
        .frame(maxWidth: .infinity, alignment: .leading)
      }
      .buttonStyle(.plain)
      .keyboardShortcut(",", modifiers: .command)
      
      Divider()

      // 显示 pastecuts
      Button(action: {
        WindowManager.shared.toggleWindow();
      }) {
        HStack {
          Image(systemName: "doc.on.clipboard")
          Text("显示应用")
          Spacer()
          Text("⌘⇧C").font(.system(size: 12)).foregroundColor(.secondary)
        }
        .padding(.horizontal, 12)
        .frame(maxWidth: .infinity, alignment: .leading)
      }
      .buttonStyle(.plain)
      
      // // 检查更新
      // Button(action: {
      //   checkForUpdates()
      // }) {
      //   HStack {
      //     Image(systemName: "arrow.clockwise")
      //     Text("检查更新")
      //   }
      //   .frame(maxWidth: .infinity, alignment: .leading)
      // }
      // .buttonStyle(.plain)
      
      Divider()
      
      // 退出应用
      Button(action: {
        NSApplication.shared.terminate(nil)
      }) {
        HStack {
          Image(systemName: "power")
          Text("退出")
          Spacer()
          Text("⌘ Q").font(.system(size: 12)).foregroundColor(.secondary)
        }
        .padding(.horizontal, 12)
        .frame(maxWidth: .infinity, alignment: .leading)
      }
      .buttonStyle(.plain)
    }
    .padding(.vertical, 8)
    .frame(width: 140, alignment: .leading)
  }
  
//   private func checkForUpdates() {
//     // 这里可以添加检查更新的逻辑
//     // 暂时显示一个简单的提示
//     let alert = NSAlert()
//     alert.messageText = "检查更新"
//     alert.informativeText = "当前已是最新版本"
//     alert.alertStyle = .informational
//     alert.addButton(withTitle: "确定")
//     alert.runModal()
//   }
}

#Preview {
  MenuBarView()
}