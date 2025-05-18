import AppKit
import HotKey
import SwiftUI

@main
struct pastecutsApp: App {
  @StateObject private var windowManager = WindowManager.shared

  // init() {
  //   NSApplication.shared.hide(nil) // 启动时隐藏 Dock 图标
  //   DispatchQueue.main.async {
  //     windowManager.showWindow() // 启动时直接显示 Panel
  //   }
  // }

  var body: some Scene {
    Settings {
      EmptyView().onAppear {
        DispatchQueue.main.async {
          windowManager.showWindow() // 启动时显示 Panel
        }
      }
    }
  }
}

// MARK: - Window Manager

class WindowManager: ObservableObject {
  static let shared = WindowManager()
  private init() {
    print("WindowManager initialized")
    setup()
  }

  private var panel: NSPanel? // 改用 NSPanel
  private var hotKey: HotKey?
  private var currentScreen: NSScreen?

  // 窗口配置参数
  private let windowHeight: CGFloat = 340
  private let animationDuration: TimeInterval = 0.2

  private func setup() {
    setupHotkey()
    checkAccessibilityPermissions()
    setupNotificationObservers()
  }
}

// MARK: - 窗口操作

extension WindowManager {
  func toggleWindow() {
    DispatchQueue.main.async {
      if self.panel?.isVisible == true {
        self.hideWindow()
      } else {
        self.showWindow()
      }
    }
  }

  func showWindow() {
    guard let screen = getActiveScreen() else { return }
    currentScreen = screen

    if panel == nil {
      createWindow(for: screen)
    }

    let screenFrame = screen.frame
    let screenVisibleFrame = screen.visibleFrame // 获取可见区域的frame
    panel?.orderFront(nil)

    // 先设置初始位置并隐藏
    panel?.alphaValue = 0
    panel?.setFrame(
      NSRect(
        x: screenFrame.minX,
        y: screenVisibleFrame.minY - windowHeight, // 使用可见区域的minY
        width: screenFrame.width,
        height: windowHeight
      ),
      display: false
    )

    // 执行动画
    // 延迟一帧再触发动画
    DispatchQueue.main.asyncAfter(deadline: .now() + 0.01) {
      // 确保窗口已创建但尚未显示
      NSAnimationContext.runAnimationGroup { [weak self] context in
        guard let self = self else { return }
        context.duration = self.animationDuration
        context.timingFunction = .init(name: .easeInEaseOut)
        context.allowsImplicitAnimation = true

        // 同时执行位置和透明度动画
        self.panel?.animator().alphaValue = 1.0
        self.panel?.animator().setFrame(
          NSRect(
            x: screenFrame.minX,
            y: screenVisibleFrame.minY, // 使用可见区域的minY
            width: screenFrame.width,
            height: self.windowHeight
          ),
          display: true
        )
        self.panel?.makeKeyAndOrderFront(nil) // 确保 panel 成为 key window
      }
    }
  }

  private func hideWindow() {
    guard let screen = currentScreen else { return }
    let screenFrame = screen.frame
    let screenVisibleFrame = screen.visibleFrame // 获取可见区域的frame

    NSAnimationContext.runAnimationGroup { [weak self] context in
      guard let self = self else { return }
      context.duration = self.animationDuration
      context.timingFunction = .init(name: .easeInEaseOut)

      self.panel?.animator().setFrame(
        NSRect(
          x: screenFrame.minX,
          y: screenVisibleFrame.minY - self.windowHeight, // 使用可见区域的minY
          width: screenFrame.width,
          height: self.windowHeight
        ),
        display: true
      )
    } completionHandler: { [weak self] in
      self?.panel?.orderOut(nil)
    }
  }
}

class CustomPanel: NSPanel {
  override var canBecomeKey: Bool {
    return true
  }
}

// MARK: - 窗口配置

extension WindowManager {
  private func createWindow(for _: NSScreen) {
    panel = CustomPanel(
      contentRect: .zero,
      styleMask: [.nonactivatingPanel, .fullSizeContentView, .borderless],
      backing: .buffered,
      defer: false
    )

    guard let panel = panel else { return }

    // 配置 Panel 特性
    let visualEffectView = NSVisualEffectView()
    visualEffectView.blendingMode = .withinWindow
    visualEffectView.material = .hudWindow
    visualEffectView.state = .active

    // 添加半透明黑色背景
    visualEffectView.wantsLayer = true
    visualEffectView.layer?.backgroundColor = NSColor(white: 0, alpha: 0.3).cgColor

    panel.contentView = visualEffectView

    let hostingView = NSHostingView(rootView: ContentView())
    visualEffectView.addSubview(hostingView)
    hostingView.translatesAutoresizingMaskIntoConstraints = false
    NSLayoutConstraint.activate([
      hostingView.leadingAnchor.constraint(equalTo: visualEffectView.leadingAnchor),
      hostingView.trailingAnchor.constraint(equalTo: visualEffectView.trailingAnchor),
      hostingView.topAnchor.constraint(equalTo: visualEffectView.topAnchor),
      hostingView.bottomAnchor.constraint(equalTo: visualEffectView.bottomAnchor),
    ])

    panel.isFloatingPanel = true
    panel.isMovable = false
    panel.isReleasedWhenClosed = false
    panel.becomesKeyOnlyIfNeeded = true

    panel.contentView?.wantsLayer = true
    panel.contentView?.layer?.borderWidth = 0.5
    panel.contentView?.layer?.borderColor = NSColor.black.cgColor // 设置你想要的颜色

    // 视觉效果
    panel.isOpaque = false // 设置为不透明
    panel.backgroundColor = NSColor.clear // 设置透明背景色
    panel.hasShadow = false

    // 层级和行为
    panel.level = .mainMenu
    panel.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary]

    // 标题栏
    panel.titlebarAppearsTransparent = true
    panel.titleVisibility = .hidden
    panel.standardWindowButton(.closeButton)?.isHidden = true
    panel.standardWindowButton(.miniaturizeButton)?.isHidden = true
    panel.standardWindowButton(.zoomButton)?.isHidden = true
  }
}

// MARK: - 系统集成

extension WindowManager {
  private func getActiveScreen() -> NSScreen? {
    let mouseLocation = NSEvent.mouseLocation
    return NSScreen.screens.first { $0.frame.contains(mouseLocation) }
  }

  private func checkAccessibilityPermissions() {
    let options = NSDictionary(object: kCFBooleanTrue!, forKey: kAXTrustedCheckOptionPrompt.takeUnretainedValue() as NSString) as CFDictionary
    guard AXIsProcessTrustedWithOptions(options) else {
      print("需要辅助功能权限")
      return
    }
  }

  private func setupNotificationObservers() {
    NotificationCenter.default.addObserver(
      self,
      selector: #selector(handleScreenChange),
      name: NSApplication.didChangeScreenParametersNotification,
      object: nil
    )
  }

  @objc private func handleScreenChange() {
    // guard let screen = currentScreen else { return }
    showWindow()
  }
}

// MARK: - 快捷键管理

extension WindowManager {
  private func setupHotkey() {
    hotKey = HotKey(
      key: .e,
      modifiers: [.command, .shift],
      keyDownHandler: { [weak self] in
        self?.toggleWindow()
      }
    )
  }
}
