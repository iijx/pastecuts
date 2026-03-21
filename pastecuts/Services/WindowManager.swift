import AppKit
import HotKey
import SwiftUI

class WindowManager {
  // 单例模式，方便全局访问
  static let shared = WindowManager()
  private init() {
    print("WindowManager initialized")
    setup() // 初始化时自动设置
  }

  // NSPanel 用于自定义浮动窗口（比 NSWindow 更适合做工具条/面板）
  private var panel: NSPanel?
  // 快捷键对象，用于监听全局热键
  private var hotKey: HotKey?
  // 当前窗口所在屏幕（多屏支持）
  private var currentScreen: NSScreen?
  // 全局点击监听，用于点击外部自动关闭面板
  private var globalClickMonitor: Any?
  
  // 窗口可见状态
  var isWindowVisible: Bool = false

  // 窗口高度
  private let windowHeight: CGFloat = 380
  // 动画时长
  private let animationDuration: TimeInterval = 0.3

  // 初始化设置，包括热键、辅助权限、屏幕变化监听
  private func setup() {
    setupHotkey()
    checkAccessibilityPermissions()
    setupNotificationObservers()
  }
}

// MARK: - 窗口操作相关方法

extension WindowManager {
  /// 切换窗口显示/隐藏状态
  func toggleWindow() {
    DispatchQueue.main.async {
      if self.panel?.isVisible == true {
        self.hideWindow()
      } else {
        self.showWindow()
      }
    }
  }

  /// 显示窗口（带动画）
  func showWindow() {
    // 获取当前鼠标所在屏幕
    guard let screen = getActiveScreen() else { return }
    currentScreen = screen

    // 如果 panel 尚未创建，则先创建
    if panel == nil {
      createWindow() // Changed: Removed 'for: screen' as parameter is unused in createWindow
    }

    guard let panel = panel else { return } // 确保 panel 存在

    let screenFrame = screen.frame
    let screenVisibleFrame = screen.visibleFrame // 屏幕可见区域（排除 Dock、菜单栏）

    // 1. 设置动画的初始状态：完全透明，并位于屏幕可见区域下方 (动画起始位置)
    panel.alphaValue = 0.0 // 从完全透明开始淡入
    let initialFrame = NSRect(
      x: screenFrame.minX,
      y: screenVisibleFrame.minY - windowHeight, // 从屏幕可见区域下方开始
      width: screenFrame.width,
      height: windowHeight
    )
    panel.setFrame(initialFrame, display: false) // 设置初始位置，不立即显示

    // 2. 将窗口置于最前，此时它是透明的并在初始位置
    panel.orderFront(nil) // 将窗口置于最前

    // 3. 使用 NSAnimationContext 执行动画
    NSAnimationContext.runAnimationGroup { [weak self] context in
      context.duration = self?.animationDuration ?? 0.3
      context.timingFunction = .init(name: .easeInEaseOut)

      // 同时执行位置和透明度动画到最终状态
      panel.animator().alphaValue = 1.0 // 渐显到完全不透明
      panel.animator().setFrame(
        NSRect(
          x: screenFrame.minX,
          y: screenVisibleFrame.minY, // 滑动到可见区域底部
          width: screenFrame.width,
          height: self?.windowHeight ?? 0
        ),
        display: true // 确保在动画过程中正确显示
      )
    }

    // 4. 使 panel 成为主窗口并再次确保它在最前
    panel.makeKeyAndOrderFront(nil) // 使 panel 成为主窗口
    
    // 5. 添加全局点击监听，点击面板外部时自动隐藏
    addGlobalClickMonitor()
    
    // 6. 更新状态
    isWindowVisible = true
  }

  /// 添加全局点击监听，实现点击外部自动关闭
  private func addGlobalClickMonitor() {
    removeGlobalClickMonitor()
    globalClickMonitor = NSEvent.addGlobalMonitorForEvents(matching: [.leftMouseDown, .rightMouseDown]) { [weak self] event in
      guard let self = self, let panel = self.panel, panel.isVisible else { return }
      // 如果点击不在面板窗口内，则隐藏
      let mouseLocation = NSEvent.mouseLocation
      if !panel.frame.contains(mouseLocation) {
        self.hideWindow()
      }
    }
  }

  /// 移除全局点击监听
  private func removeGlobalClickMonitor() {
    if let monitor = globalClickMonitor {
      NSEvent.removeMonitor(monitor)
      globalClickMonitor = nil
    }
  }

  /// 隐藏窗口（带动画）
  private func hideWindow() {
    guard let panel = panel, let screen = currentScreen else { return }
    let screenFrame = screen.frame
    let screenVisibleFrame = screen.visibleFrame

    NSAnimationContext.runAnimationGroup { [weak self] context in
      context.duration = self?.animationDuration ?? 0.3
      context.timingFunction = .init(name: .easeInEaseOut)

      // 同时执行位置和透明度动画
      panel.animator().alphaValue = 0.0 // 渐变至完全透明
      panel.animator().setFrame(
        NSRect(
          x: screenFrame.minX,
          y: screenVisibleFrame.minY - (self?.windowHeight ?? 0),
          width: screenFrame.width,
          height: self?.windowHeight ?? 0
        ),
        display: true
      )
    } completionHandler: { [weak self] in
      panel.orderOut(nil) // 动画结束后彻底隐藏
      // 移除全局点击监听
      self?.removeGlobalClickMonitor()
      // 更新状态
      DispatchQueue.main.async {
        self?.isWindowVisible = false
      }
    }
  }
}

// MARK: - 自定义 NSPanel，允许成为 key window

class CustomPanel: NSPanel {
  override var canBecomeKey: Bool {
    return true
  }
}

// MARK: - 窗口创建与配置
extension WindowManager {
  /// 创建自定义浮动窗口（Panel）
  private func createWindow() { // Changed: Removed unused 'screen' parameter
    // 创建 panel，采用无边框、全尺寸内容视图、非激活面板样式
    panel = CustomPanel(
      contentRect: .zero,
      styleMask: [.nonactivatingPanel, .fullSizeContentView, .borderless],
      backing: .buffered,
      defer: false
    )

    guard let panel = panel else { return }

    // 创建一个基础的 NSView 作为 contentView，我们将在这个 view 上设置颜色
    let backgroundView = NSView()
    backgroundView.wantsLayer = true // 必须设置 wantsLayer 为 true才能修改 layer 属性
    panel.contentView = backgroundView

    // SwiftUI 的 ContentView 作为主内容
    let contentView = ContentView()
    // Make the hosting view's root background clear so VisualEffectView in ContentView can blur content behind the panel.
    let hostingView = NSHostingView(rootView: contentView.background(Color.clear))
    backgroundView.addSubview(hostingView)
    hostingView.translatesAutoresizingMaskIntoConstraints = false
    NSLayoutConstraint.activate([
      hostingView.leadingAnchor.constraint(equalTo: backgroundView.leadingAnchor),
      hostingView.trailingAnchor.constraint(equalTo: backgroundView.trailingAnchor),
      hostingView.topAnchor.constraint(equalTo: backgroundView.topAnchor),
      hostingView.bottomAnchor.constraint(equalTo: backgroundView.bottomAnchor),
    ])

    // Panel 行为和外观配置
    panel.isFloatingPanel = true
    panel.isMovable = false
    panel.isReleasedWhenClosed = false
    panel.becomesKeyOnlyIfNeeded = true

    panel.isOpaque = false
    panel.backgroundColor = .clear // Panel 本身透明
    panel.hasShadow = false

    // 层级和行为
    panel.level = .mainMenu
    panel.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary]

    // 隐藏标题栏和按钮
    panel.titlebarAppearsTransparent = true
    panel.titleVisibility = .hidden
    panel.standardWindowButton(.closeButton)?.isHidden = true
    panel.standardWindowButton(.miniaturizeButton)?.isHidden = true
    panel.standardWindowButton(.zoomButton)?.isHidden = true
  }
}

// MARK: - 系统集成相关方法

extension WindowManager {
  /// 获取当前鼠标所在屏幕（多屏支持）
  private func getActiveScreen() -> NSScreen? {
    let mouseLocation = NSEvent.mouseLocation
    return NSScreen.screens.first { $0.frame.contains(mouseLocation) }
  }

  /// 检查辅助功能权限（用于全局快捷键等功能）
  private func checkAccessibilityPermissions() {
    let options = NSDictionary(object: kCFBooleanTrue!, forKey: kAXTrustedCheckOptionPrompt.takeUnretainedValue() as NSString) as CFDictionary
    guard AXIsProcessTrustedWithOptions(options) else {
      print("需要辅助功能权限")
      return
    }
  }

  /// 监听屏幕参数变化（如分辨率、外接显示器变化）
  private func setupNotificationObservers() {
    NotificationCenter.default.addObserver(
      self,
      selector: #selector(handleScreenChange),
      name: NSApplication.didChangeScreenParametersNotification,
      object: nil
    )
  }

  /// 屏幕变化时处理窗口位置和状态
  @objc private func handleScreenChange() {
    // If panel is not visible, do nothing.
    guard panel?.isVisible == true else { return }

    if let newActiveScreen = getActiveScreen() {
      currentScreen = newActiveScreen // Update currentScreen reference

      let expectedFrame = NSRect(
        x: newActiveScreen.frame.minX,
        y: newActiveScreen.visibleFrame.minY,
        width: newActiveScreen.frame.width,
        height: windowHeight
      )

      // If panel is not on the new active screen or its frame is incorrect, reposition it.
      // A direct frame comparison panel?.frame != expectedFrame might be too precise due to potential floating point inaccuracies.
      // Checking if the panel's screen is different or if its origin y is not at the bottom of the visible frame is more robust.
      if panel?.screen != newActiveScreen || abs((panel?.frame.origin.y ?? 0) - newActiveScreen.visibleFrame.minY) > 1 {
        NSAnimationContext.runAnimationGroup { [weak self] context in
          context.duration = self?.animationDuration ?? 0.2 // Shorter duration for adjustment
          context.timingFunction = .init(name: .easeInEaseOut)
          self?.panel?.animator().setFrame(expectedFrame, display: true)
        }
      }
    } else {
      // No active screen found (e.g., monitor disconnected, mouse not on a screen).
      // Hide the panel if it was visible.
      hideWindow()
    }
  }
}

// MARK: - 快捷键管理

extension WindowManager {
  /// 设置全局快捷键（Command+Shift+E）用于显示/隐藏窗口
  private func setupHotkey() {
    hotKey = HotKey(
      key: .c,
      modifiers: [.command, .shift],
      keyDownHandler: { [weak self] in
        self?.toggleWindow()
      }
    )
  }
}
