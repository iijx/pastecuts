import SwiftUI
import AppKit

struct AgentAction: Identifiable {
  let id = UUID()
  let systemImageName: String
  let name: String // For accessibility or future tooltips
  let action: () -> Void
}

struct AgentActionView: View {
  // Placeholder actions - these will be context-dependent later
  @State private var agentActions: [AgentAction] = [
    AgentAction(systemImageName: "arrow.down.right.and.arrow.up.left", name: "Compress", action: { print("Compress Tapped") }),
    AgentAction(systemImageName: "character.bubble", name: "Translate", action: { print("Translate Tapped") }),
    AgentAction(systemImageName: "text.viewfinder", name: "OCR", action: { print("OCR Tapped") }),
    AgentAction(systemImageName: "eyedropper.halffull", name: "Color Convert", action: { print("Color Convert Tapped") }),
    // Add more placeholder actions here
  ]

  @Environment(\.openWindow) private var openWindow

  // TODO: Later, these actions should be dynamically determined based on the selected clip item type.

  var body: some View {
    HStack(spacing: 10) { // Adjust spacing as needed
      // ForEach(agentActions) { agentAction in
      //   Button(action: agentAction.action) {
      //     Image(systemName: agentAction.systemImageName)
      //       .font(.system(size: 16)) // Adjust icon size
      //       .foregroundStyle(.primary.opacity(0.7)) // 使用最新的 foregroundStyle
      //   }
      //   .buttonStyle(.plain) // 使用最新的按钮样式语法
      //   .help(agentAction.name) // Tooltip
      // }

      // // 分割线
      // Rectangle()
      //   .fill(.primary.opacity(0.3)) // 使用最新的颜色语法
      //   .frame(width: 1, height: 16)

      // 设置按钮
      Button(action: {
        openWindow(id: "appPreferencesWindow")
        // 激活应用程序，使设置窗口显示在最前面
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.1) {
          NSApp.activate(ignoringOtherApps: true)
        }
      }) {
        Image(systemName: "gearshape")
          .font(.system(size: 16))
          .foregroundStyle(.primary.opacity(0.7))
      }
      .buttonStyle(.plain)
      .help("设置")
      .keyboardShortcut(",", modifiers: .command)
    }
    .padding(.horizontal, 8) // Add some padding if it's a distinct group
  }
}

#if DEBUG
  struct AgentActionView_Previews: PreviewProvider {
    static var previews: some View {
      AgentActionView()
        .padding()
        .background(.gray.opacity(0.2))
    }
  }
#endif
