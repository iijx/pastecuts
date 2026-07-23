import SwiftUI

// MARK: - 设置行组件

struct SettingRow<Content: View>: View {
  let title: String
  let content: Content

  init(title: String, @ViewBuilder content: () -> Content) {
    self.title = title
    self.content = content()
  }

  var body: some View {
    HStack {
      Text(title)
        .frame(minWidth: 120, maxWidth: 140, alignment: .leading)

      Spacer()

      content
    }
    .padding(.vertical, 4)
  }
}

struct SettingRowWithDivider<Content: View>: View {
  @Environment(\.colorScheme) private var colorScheme
  let title: String
  let subtitle: String?
  let isLast: Bool
  let content: Content

  init(title: String, subtitle: String? = nil, isLast: Bool = false, @ViewBuilder content: () -> Content) {
    self.title = title
    self.subtitle = subtitle
    self.isLast = isLast
    self.content = content()
  }

  var body: some View {
    VStack(spacing: 0) {
      HStack {
        Text(title)
          .font(.system(size: 14, weight: .medium))
          .foregroundColor(.primary)

        Spacer()
        if let subtitle = subtitle {
          Text(subtitle)
            .font(.system(size: 12, weight: .medium))
            .foregroundColor(PastecutsTheme.secondaryText(colorScheme))
        }

        content
      }
      .padding(.horizontal, 16)
      .padding(.vertical, 13)

      if !isLast {
        Rectangle()
          .fill(PastecutsTheme.hairline(colorScheme))
          .frame(height: 0.7)
          .padding(.leading, 16)
      }
    }
  }
}

struct ShortcutDisplay: View {
  let shortcut: String

  init(_ shortcut: String) {
    self.shortcut = shortcut
  }

  var body: some View {
    Text(shortcut)
      .font(.system(size: 13, weight: .semibold, design: .monospaced))
      .foregroundStyle(.secondary)
      .padding(.horizontal, 8)
      .padding(.vertical, 4)
      .background(.thinMaterial, in: RoundedRectangle(cornerRadius: 8, style: .continuous))
  }
}
