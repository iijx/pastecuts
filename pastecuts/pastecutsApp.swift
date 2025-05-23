import AppKit
import HotKey
import SwiftUI

// 应用程序主入口，采用 SwiftUI 的 @main 属性标记
@main
struct pastecutsApp: App {
  // 使用 @StateObject 管理窗口管理器的单例实例
  @StateObject private var windowManager = WindowManager.shared

  // 应用主场景，这里用 Settings 场景来承载主逻辑（隐藏主窗口，直接用自定义窗口）
  var body: some Scene {
    Settings {
      // EmptyView 作为占位，onAppear 时显示自定义 Panel
      EmptyView().onAppear {
        DispatchQueue.main.async {
          windowManager.showWindow() // 启动时显示 Panel
        }
      }
    }
  }
}

// MARK: - 窗口管理器（单例）
class WindowManager: ObservableObject {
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
      createWindow(for: screen)
    }

    let screenFrame = screen.frame
    let screenVisibleFrame = screen.visibleFrame // 屏幕可见区域（排除 Dock、菜单栏）

    // 先设置初始位置和透明度
    panel?.alphaValue = 0
    panel?.setFrame(
      NSRect(
        x: screenFrame.minX,
        y: screenVisibleFrame.minY - windowHeight, // 初始位置在可见区域下方
        width: screenFrame.width,
        height: windowHeight
      ),
      display: false
    )
    
    // 确保 panel 存在，如果不存在则创建 (通常在 init 中已创建)
    if panel == nil {
      createWindow(for: screen)
      guard panel != nil else {
        // log error or handle
        return
      }
    }

    // 1. 设置动画的初始状态：完全透明，并位于屏幕顶部 (动画起始位置)
    panel?.alphaValue = 0.0
    let initialFrame = NSRect(
      x: screenFrame.minX,
      y: screenFrame.maxY, // 从屏幕顶部开始 (与 hideWindow 的目标位置对应)
      width: screenFrame.width,
      height: windowHeight // 使用 self.windowHeight 如果在类作用域内，此处假设 windowHeight 是可访问的属性或变量
    )
    panel?.setFrame(initialFrame, display: false) // 设置初始位置，不立即显示

    // 2. 将窗口置于最前，此时它是透明的并在初始位置
    panel?.orderFront(nil) // 将窗口置于最前

    // 3. 使用 NSAnimationContext 执行动画
    NSAnimationContext.runAnimationGroup { [weak self] context in
      guard let self = self else { return }
      context.duration = self.animationDuration
      context.timingFunction = .init(name: .easeInEaseOut)
      
      // 同时执行位置和透明度动画到最终状态
      self.panel?.animator().alphaValue = 1.0 // 渐显到完全不透明
      self.panel?.animator().setFrame(
        NSRect(
          x: screenFrame.minX,
          y: screenVisibleFrame.minY, // 滑动到可见区域底部
          width: screenFrame.width,
          height: self.windowHeight
        ),
        display: true // 确保在动画过程中正确显示
      )
    }
    
    // 4. 使 panel 成为主窗口并再次确保它在最前
    panel?.makeKeyAndOrderFront(nil) // 使 panel 成为主窗口
  }

  /// 隐藏窗口（带动画）
  private func hideWindow() {
    guard let screen = currentScreen else { return }
    let screenFrame = screen.frame
    let screenVisibleFrame = screen.visibleFrame

    NSAnimationContext.runAnimationGroup { [weak self] context in
      guard let self = self else { return }
      context.duration = self.animationDuration
      context.timingFunction = .init(name: .easeInEaseOut)

      // 同时执行位置和透明度动画
      self.panel?.animator().alphaValue = 0.6
      self.panel?.animator().setFrame(
        NSRect(
          x: screenFrame.minX,
          y: screenVisibleFrame.minY - self.windowHeight,
          width: screenFrame.width,
          height: self.windowHeight
        ),
        display: true
      )
    } completionHandler: { [weak self] in
      self?.panel?.orderOut(nil) // 动画结束后彻底隐藏
      self?.panel?.alphaValue = 1.0 // 重置透明度，为下次显示做准备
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
  private func createWindow(for _: NSScreen) {
    // 创建 panel，采用无边框、全尺寸内容视图、非激活面板样式
    panel = CustomPanel(
      contentRect: .zero,
      styleMask: [.nonactivatingPanel, .fullSizeContentView, .borderless],
      backing: .buffered,
      defer: false
    )

    guard let panel = panel else { return }

    // 配置 Panel 的视觉效果（毛玻璃、半透明白色背景，更接近 Vision Pro 风格）
    let visualEffectView = NSVisualEffectView()
    visualEffectView.blendingMode = .behindWindow // .withinWindow
    visualEffectView.material = .hudWindow // Vision Pro 风格推荐 ultraThinMaterial， 最开始是 .hudWindow
    visualEffectView.state = .active


    // 设置半透明黑色遮罩提升对比度
    // let maskLayer = CALayer()
    // maskLayer.backgroundColor = NSColor(white: 0, alpha: 0.9).cgColor // 你可以调整 alpha
    // maskLayer.frame = visualEffectView.bounds
    // maskLayer.autoresizingMask = [.layerWidthSizable, .layerHeightSizable]
    // visualEffectView.layer?.addSublayer(maskLayer)

    // 设置半透明白色背景
    visualEffectView.wantsLayer = true
    visualEffectView.layer?.backgroundColor = NSColor(white: 1, alpha: 0.9).cgColor


    panel.contentView = visualEffectView

    // 用 SwiftUI 的 ContentView 作为主内容
    let hostingView = NSHostingView(rootView: ContentView())
    visualEffectView.addSubview(hostingView)
    hostingView.translatesAutoresizingMaskIntoConstraints = false
    NSLayoutConstraint.activate([
      hostingView.leadingAnchor.constraint(equalTo: visualEffectView.leadingAnchor),
      hostingView.trailingAnchor.constraint(equalTo: visualEffectView.trailingAnchor),
      hostingView.topAnchor.constraint(equalTo: visualEffectView.topAnchor),
      hostingView.bottomAnchor.constraint(equalTo: visualEffectView.bottomAnchor),
    ])

    // Panel 行为和外观配置
    panel.isFloatingPanel = true // 浮动面板
    panel.isMovable = false // 不允许拖动
    panel.isReleasedWhenClosed = false // 关闭时不释放
    panel.becomesKeyOnlyIfNeeded = true // 仅在需要时成为 key window

    // 边框样式
    panel.contentView?.wantsLayer = true
    panel.contentView?.layer?.borderWidth = 0.5
    panel.contentView?.layer?.borderColor = NSColor.black.cgColor // 黑色边框

    // 视觉效果
    panel.isOpaque = false // 不透明
    panel.backgroundColor = NSColor.clear // 透明背景
    panel.hasShadow = false // 无阴影

    // 层级和行为
    panel.level = .mainMenu // 层级高于普通窗口
    panel.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary] // 支持所有空间和全屏辅助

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

  /// 屏幕变化时自动重新显示窗口
  @objc private func handleScreenChange() {
    // guard let screen = currentScreen else { return }
    showWindow()
  }
}

// MARK: - 快捷键管理
extension WindowManager {
  /// 设置全局快捷键（Command+Shift+E）用于显示/隐藏窗口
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
