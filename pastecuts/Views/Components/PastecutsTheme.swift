import SwiftUI

enum PastecutsTheme {
  static let panelCorner: CGFloat = 24
  static let controlCorner: CGFloat = 14
  static let cardCorner: CGFloat = 18
  static let compactCorner: CGFloat = 10

  static let panelPadding: CGFloat = 14
  static let contentGap: CGFloat = 12

  static func panelTint(_ scheme: ColorScheme) -> Color {
    scheme == .dark ? Color.white.opacity(0.07) : Color.white.opacity(0.34)
  }

  static func raisedTint(_ scheme: ColorScheme) -> Color {
    scheme == .dark ? Color.white.opacity(0.10) : Color.white.opacity(0.56)
  }

  static func controlTint(_ scheme: ColorScheme) -> Color {
    scheme == .dark ? Color.white.opacity(0.11) : Color.white.opacity(0.62)
  }

  static func activeTint(_ scheme: ColorScheme) -> Color {
    scheme == .dark ? Color.white.opacity(0.18) : Color.white.opacity(0.78)
  }

  static func innerTint(_ scheme: ColorScheme) -> Color {
    scheme == .dark ? Color.black.opacity(0.18) : Color.white.opacity(0.42)
  }

  static func stroke(_ scheme: ColorScheme, active: Bool = false) -> Color {
    if active {
      return Color.accentColor.opacity(scheme == .dark ? 0.82 : 0.70)
    }
    return scheme == .dark ? Color.white.opacity(0.18) : Color.white.opacity(0.72)
  }

  static func shadow(_ scheme: ColorScheme) -> Color {
    scheme == .dark ? Color.black.opacity(0.42) : Color.black.opacity(0.13)
  }

  static func hairline(_ scheme: ColorScheme) -> Color {
    scheme == .dark ? Color.white.opacity(0.12) : Color.black.opacity(0.08)
  }

  static func secondaryText(_ scheme: ColorScheme) -> Color {
    scheme == .dark ? Color.white.opacity(0.62) : Color.black.opacity(0.54)
  }
}

struct GlassPanelModifier<S: InsettableShape>: ViewModifier {
  @Environment(\.colorScheme) private var colorScheme
  let shape: S
  var tintOpacity: Double = 1
  var active: Bool = false
  var shadowRadius: CGFloat = 18
  var shadowY: CGFloat = 8

  func body(content: Content) -> some View {
    content
      .background {
        shape
          .fill(.ultraThinMaterial)
          .overlay(shape.fill(PastecutsTheme.panelTint(colorScheme).opacity(tintOpacity)))
      }
      .overlay {
        shape
          .strokeBorder(PastecutsTheme.stroke(colorScheme, active: active), lineWidth: active ? 1.4 : 0.8)
      }
      .shadow(color: PastecutsTheme.shadow(colorScheme), radius: shadowRadius, x: 0, y: shadowY)
  }
}

struct GlassControlModifier<S: InsettableShape>: ViewModifier {
  @Environment(\.colorScheme) private var colorScheme
  let shape: S
  var isActive: Bool = false

  func body(content: Content) -> some View {
    content
      .background {
        shape
          .fill(.thinMaterial)
          .overlay(shape.fill(isActive ? PastecutsTheme.activeTint(colorScheme) : PastecutsTheme.controlTint(colorScheme)))
      }
      .overlay {
        shape.strokeBorder(PastecutsTheme.stroke(colorScheme, active: isActive), lineWidth: isActive ? 1.2 : 0.7)
      }
      .shadow(color: PastecutsTheme.shadow(colorScheme).opacity(isActive ? 0.85 : 0.35), radius: isActive ? 10 : 5, x: 0, y: isActive ? 4 : 2)
  }
}

extension View {
  func glassPanel<S: InsettableShape>(
    _ shape: S,
    tintOpacity: Double = 1,
    active: Bool = false,
    shadowRadius: CGFloat = 18,
    shadowY: CGFloat = 8
  ) -> some View {
    modifier(GlassPanelModifier(shape: shape, tintOpacity: tintOpacity, active: active, shadowRadius: shadowRadius, shadowY: shadowY))
  }

  func glassControl<S: InsettableShape>(_ shape: S, isActive: Bool = false) -> some View {
    modifier(GlassControlModifier(shape: shape, isActive: isActive))
  }
}
