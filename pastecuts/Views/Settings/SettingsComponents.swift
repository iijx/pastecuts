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
          .font(.system(size: 14))
          .foregroundColor(.primary)

        Spacer()
        if let subtitle = subtitle {
          Text(subtitle)
            .font(.system(size: 12))
            .foregroundColor(.secondary)
        }

        content
      }
      .padding(.horizontal, 16)
      .padding(.vertical, 12)

      if !isLast {
        Divider()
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
      .font(.system(.body, design: .monospaced))
      .foregroundStyle(.secondary)
      .padding(.horizontal, 8)
      .padding(.vertical, 4)
      .background(.quaternary, in: RoundedRectangle(cornerRadius: 4))
  }
}
