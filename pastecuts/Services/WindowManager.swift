import AppKit
import HotKey
import SwiftUI

@MainActor
class WindowManager: NSObject, NSWindowDelegate {
  // 单例模式，方便全局访问
  static let shared = WindowManager()
  private override init() {
    print("WindowManager initialized")
    super.init()
    setup() // 初始化时自动设置
  }

  // NSPanel 用于自定义浮动窗口（比 NSWindow 更适合做工具条/面板）
  private var panel: NSPanel?
  // 快捷键对象，用于监听全局热键
  private var hotKey: HotKey?
  // 当前窗口所在屏幕（多屏支持）
  private var currentScreen: NSScreen?
  
  // 动画状态
  private var isAnimating: Bool = false
  private var animationGeneration: Int = 0

  // 窗口高度
  private let windowHeight: CGFloat = 380
  // 动画时长
  private let animationDuration: TimeInterval = 0.25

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
    print("WindowManager: toggleWindow() called. isAnimating=\(isAnimating), panel.isVisible=\(panel?.isVisible ?? false)")
    guard !isAnimating else {
      print("WindowManager: Ignoring toggle because animation is in progress")
      return
    }
    
    if panel?.isVisible == true {
      hideWindow()
    } else {
      showWindow()
    }
  }

  /// 显示窗口（带动画）
  func showWindow() {
    print("WindowManager: showWindow() started")
    guard !isAnimating else { return }
    
    // 获取当前鼠标所在屏幕
    guard let screen = getActiveScreen() ?? NSScreen.main else {
      print("WindowManager: showWindow() failed to get screen")
      return
    }
    currentScreen = screen

    // 如果 panel 尚未创建，则先创建
    if panel == nil {
      print("WindowManager: Creating panel")
      createWindow()
    }

    guard let panel = panel else {
      print("WindowManager: Panel is nil after creation")
      return
    }
    
    isAnimating = true
    animationGeneration += 1
    let generation = animationGeneration
    print("WindowManager: showWindow() details. Generation=\(generation), screenFrame=\(screen.frame), visibleFrame=\(screen.visibleFrame)")

    let screenFrame = screen.frame
    let screenVisibleFrame = screen.visibleFrame // 屏幕可见区域（排除 Dock、菜单栏）

    // 1. 设置动画的初始状态：位于屏幕可见区域下方 (动画起始位置)
    panel.alphaValue = 1.0 // 保持不透明，只做位置的滑动动画，彻底避免 alphaValue 的渲染 Bug
    let initialFrame = NSRect(
      x: screenFrame.minX,
      y: screenVisibleFrame.minY - windowHeight, // 从屏幕可见区域下方开始
      width: screenFrame.width,
      height: windowHeight
    )
    panel.setFrame(initialFrame, display: false) // 设置初始位置，不立即显示

    // 2. 将窗口置于最前，激活 App 以保证窗口正常浮动和获取焦点
    NSApp.activate(ignoringOtherApps: true)
    panel.orderFrontRegardless() // 将窗口置于最前

    let finalFrame = NSRect(
      x: screenFrame.minX,
      y: screenVisibleFrame.minY, // 滑动到可见区域底部
      width: screenFrame.width,
      height: windowHeight
    )

    // 3. 使用 NSAnimationContext 执行动画
    NSAnimationContext.runAnimationGroup { context in
      context.duration = self.animationDuration
      context.timingFunction = .init(name: .easeInEaseOut)

      // 只进行位置移动的动画
      panel.animator().setFrame(finalFrame, display: true)
    } completionHandler: { [weak self] in
      Task { @MainActor in
        print("WindowManager: showWindow() animation completed for generation=\(generation)")
        guard let self = self else { return }
        if self.animationGeneration == generation {
          self.isAnimating = false
        }
      }
    }

    // 4. 使 panel 成为 key 窗口以获取焦点
    panel.makeKeyAndOrderFront(nil)
  }

  /// 隐藏窗口（带动画）
  func hideWindow() {
    print("WindowManager: hideWindow() started")
    guard let panel = panel, panel.isVisible else { return }
    guard !isAnimating else { return }
    
    let screen = currentScreen ?? panel.screen ?? getActiveScreen() ?? NSScreen.main
    guard let screen = screen else {
      print("WindowManager: hideWindow() failed - screen is nil")
      return
    }
    
    isAnimating = true
    animationGeneration += 1
    let generation = animationGeneration

    let screenFrame = screen.frame
    let screenVisibleFrame = screen.visibleFrame

    let hiddenFrame = NSRect(
      x: screenFrame.minX,
      y: screenVisibleFrame.minY - windowHeight,
      width: screenFrame.width,
      height: windowHeight
    )

    NSAnimationContext.runAnimationGroup { context in
      context.duration = self.animationDuration
      context.timingFunction = .init(name: .easeInEaseOut)

      // 只进行位置移动的动画
      panel.animator().setFrame(hiddenFrame, display: true)
    } completionHandler: { [weak self] in
      Task { @MainActor in
        print("WindowManager: hideWindow() animation completed for generation=\(generation)")
        guard let self = self else { return }
        if self.animationGeneration == generation {
          self.panel?.orderOut(nil) // 动画结束后彻底隐藏
          self.isAnimating = false
        }
      }
    }
  }
}

// MARK: - 自定义 NSPanel，允许成为 key window 并处理 Esc 按键

class CustomPanel: NSPanel {
  override var canBecomeKey: Bool {
    return true
  }

  override func cancelOperation(_ sender: Any?) {
    // 按下 Esc 键时，隐藏窗口
    WindowManager.shared.hideWindow()
  }
}

// MARK: - 窗口创建与配置
extension WindowManager {
  /// 创建自定义浮动窗口（Panel）
  private func createWindow() {
    panel = CustomPanel(
      contentRect: .zero,
      styleMask: [.borderless, .fullSizeContentView],
      backing: .buffered,
      defer: false
    )

    guard let panel = panel else { return }

    // 创建一个基础 of NSView 作为 contentView，我们将在这个 view 上设置颜色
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
    panel.becomesKeyOnlyIfNeeded = false // 保证可以被激活为 key 窗口
    panel.hidesOnDeactivate = true // 核心：失去焦点时，系统自动隐藏（与 delegate 双重保障）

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
    guard panel?.isVisible == true else { return }

    if let newActiveScreen = getActiveScreen() {
      currentScreen = newActiveScreen

      let expectedFrame = NSRect(
        x: newActiveScreen.frame.minX,
        y: newActiveScreen.visibleFrame.minY,
        width: newActiveScreen.frame.width,
        height: windowHeight
      )

      if panel?.screen != newActiveScreen || abs((panel?.frame.origin.y ?? 0) - newActiveScreen.visibleFrame.minY) > 1 {
        NSAnimationContext.runAnimationGroup { [weak self] context in
          context.duration = self?.animationDuration ?? 0.2
          context.timingFunction = .init(name: .easeInEaseOut)
          self?.panel?.animator().setFrame(expectedFrame, display: true)
        }
      }
    } else {
      hideWindow()
    }
  }
}

// MARK: - 快捷键管理

extension WindowManager {
  /// 设置全局快捷键（Command+Shift+C）用于显示/隐藏窗口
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
