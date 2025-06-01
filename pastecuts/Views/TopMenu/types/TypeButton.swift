import AppKit
import SwiftUI
import Observation

// 水平布局的类型按钮
import SwiftUI // Ensure SwiftUI is imported, AppKit might not be needed directly here

// Horizontal layout type button
struct TypeButton: View {
  let type: FilterClipType
  let icon: String
  let title: String
  @Binding var selectedTab: FilterClipType
  let namespace: Namespace.ID // Namespace for matched geometry
  let isActive: Bool // Whether this button is currently selected
  @State private var isHovered: Bool = false

  var body: some View {
    Button(action: {
      // Animation is handled by the parent view based on `selectedTab` change
      selectedTab = type
    }) {
      ZStack {
        // If this button is active, it provides the source geometry for the slider.
        // This rectangle is clear because the visible slider is drawn in ClipTypeView.
        if isActive {
          RoundedRectangle(cornerRadius: 8)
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
          RoundedRectangle(cornerRadius: 16)
            .fill(Color("ActiveBg").opacity(0.4)) // Subtle hover background
        }

        Image(systemName: icon)
          .font(.system(size: 14, weight: .medium))
          .frame(width: 16, height: 16)          

        // Text(title)
        //   .font(.system(size: 13))
        //   .foregroundColor(.primary)
      }
      .help(title) // Moved .help() here
    }
    // .contentShape(Rectangle()) // Ensures the entire button area (including background) is tappable
    .buttonStyle(PlainButtonStyle())
    .frame(width: 42)
    .onHover { hovering in
      // No animation here for hover, keep it snappy or rely on parent's animation context if needed
      isHovered = hovering
    }
  }
}
