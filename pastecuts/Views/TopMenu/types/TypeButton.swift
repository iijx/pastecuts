import AppKit
import SwiftUI
import Observation

// Horizontal layout type button
struct TypeButton: View {
  let type: FilterClipType
  let icon: String
  let title: String
  @Binding var selectedTab: FilterClipType
  let namespace: Namespace.ID // Namespace for matched geometry
  let isActive: Bool // Whether this button is currently selected
  @State private var isHovered: Bool = false
  @Environment(\.colorScheme) private var colorScheme

  var body: some View {
    Button(action: {
      // Animation is handled by the parent view based on `selectedTab` change
      selectedTab = type
    }) {
      ZStack {
        // If this button is active, it provides the source geometry for the slider.
        // This rectangle is clear because the visible slider is drawn in ClipTypeView.
        if isActive {
          RoundedRectangle(cornerRadius: PastecutsTheme.controlCorner, style: .continuous)
            .fill(Color.clear)
            .matchedGeometryEffect(
              id: type, // ID matches this button's ClipType
              in: namespace,
              properties: .frame,
              isSource: true // This view provides the source frame
            )
        }

        // Optional: Visual hover effect for non-active buttons
        if !isActive && isHovered {
          RoundedRectangle(cornerRadius: PastecutsTheme.controlCorner, style: .continuous)
            .fill(PastecutsTheme.controlTint(colorScheme))
        }

        Image(systemName: icon)
          .font(.system(size: 14, weight: .semibold))
          .symbolRenderingMode(.hierarchical)
          .foregroundStyle(isActive ? Color.primary : PastecutsTheme.secondaryText(colorScheme))
          .frame(width: 18, height: 18)
      }
      .help(title) // Moved .help() here
    }
    // .contentShape(Rectangle()) // Ensures the entire button area (including background) is tappable
    .buttonStyle(PlainButtonStyle())
    .frame(width: 38, height: 36)
    .onHover { hovering in
      withAnimation(.easeOut(duration: 0.12)) {
        isHovered = hovering
      }
    }
  }
}
