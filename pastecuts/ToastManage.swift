import SwiftUI
import AppKit

class ToastManager {
    static let shared = ToastManager()
    private var toastPanel: NSPanel?

    private init() {}

    func showToast(message: String, duration: TimeInterval = 0.5) {
        DispatchQueue.main.async {
            self.createToastPanel(message: message)
            // 激活应用尽可能提升窗口显示的优先级
            NSApp.activate(ignoringOtherApps: true)
            self.dismissToast(after: duration)
        }
    }

    private func createToastPanel(message: String) {
        guard toastPanel == nil else { return }

        let screenFrame = NSScreen.main?.frame ?? .zero
        let toastSize = CGSize(width: 300, height: 50)
        let toastFrame = CGRect(
            x: (screenFrame.width - toastSize.width) / 2,
            y: (screenFrame.height - toastSize.height) / 2,
            width: toastSize.width,
            height: toastSize.height
        )

        let panel = ToastPanel(
            contentRect: toastFrame,
            styleMask: [.borderless, .nonactivatingPanel],
            backing: .buffered,
            defer: false
        )
        panel.isReleasedWhenClosed = false
        panel.isOpaque = false
        panel.alphaValue = 1.0
        panel.backgroundColor = NSColor.clear
        // 尝试更高的层级
        panel.level = NSWindow.Level(rawValue: Int(CGShieldingWindowLevel()) + 10)
        panel.ignoresMouseEvents = true
        panel.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary]
        // panel.orderFrontRegardless()

        let toastView = NSHostingView(rootView: ToastView(message: message))
        panel.contentView = toastView
        panel.makeKeyAndOrderFront(nil)

        self.toastPanel = panel
    }

    private func dismissToast(after duration: TimeInterval) {
        DispatchQueue.main.asyncAfter(deadline: .now() + duration) { [weak self] in
            guard let self = self, let panel = self.toastPanel else { return }
            NSAnimationContext.runAnimationGroup({ context in
                context.duration = 0.3
                panel.animator().alphaValue = 0
            }, completionHandler: {
                panel.close()
                self.toastPanel = nil
            })
        }
    }
}

class ToastPanel: NSPanel {
    override var canBecomeKey: Bool { return true }
}

struct ToastView: View {
    let message: String

    var body: some View {
        Text(message)
            .font(.system(size: 16, weight: .medium))
            .foregroundColor(.white)
            .padding()
            .background(Color.black.opacity(0.8))
            .cornerRadius(10)
            .frame(width: 300, height: 50)
    }
}