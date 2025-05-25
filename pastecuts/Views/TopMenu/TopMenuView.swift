import AppKit
import SwiftUI

struct TopMenuView: View {
  @State private var isCollapsed: Bool = true
  @State private var selectedTab: ClipType = .text
  @Binding var searchText: String
  @StateObject private var tagViewModel = TagViewModel.shared
  @StateObject private var clipTypeViewModel = ClipTypeViewModel.shared
  @Environment(\.colorScheme) private var colorScheme

  private var clipTypeView: some View {
    ClipTypeView()
  }

  var body: some View {
    ZStack {
        // Layer 1: Primary background color
        Color("PanelBg")
            .edgesIgnoringSafeArea(.all)
            
        // Layer 2: Subtle frosted glass effect on top of the primary color
        VisualEffectView(material: .hudWindow, blendingMode: .behindWindow)
            .opacity(0.1) // Reduced opacity for a subtle frosted glass effect
            .edgesIgnoringSafeArea(.all)
        

        // Layer 3: Actual content
        HStack(spacing: 12) { // Reduced spacing for more items
          clipTypeView
            .layoutPriority(0) // Lower priority, takes needed space

          SearchBar(
            searchText: $searchText
          )
          .layoutPriority(1) // Higher priority, can expand

          TagBarView()
            .layoutPriority(0) // Lower priority
          
          // Add a subtle divider if needed, or rely on spacing
          // Divider().frame(height: 20).padding(.horizontal, 4)

          AgentActionView()
            .layoutPriority(0) // Lower priority
        }
        // .padding(.horizontal, 10) // Optional: If content needs padding within the bar itself
    }
    .frame(maxWidth: .infinity)
    .frame(height: 48)
    .clipShape(RoundedRectangle(cornerRadius: 16))
    .overlay(
      RoundedRectangle(cornerRadius: 16)
        .stroke(colorScheme == .dark ? Color.white.opacity(0.15): Color.black.opacity(0.1), lineWidth: 0.5)
    )
    // .shadow(
    //     color: colorScheme == .dark ? Color.black.opacity(0.3) : Color.black.opacity(0.15),
    //     radius: 8, 
    //     x: 0, 
    //     y: 4
    // )
    .padding(.horizontal, 16) // This outer padding positions TopMenuView within its parent
    .onAppear {
      if let firstTag = tagViewModel.tags.first {
        tagViewModel.selectedTagId = firstTag.id
      }
    }
  }
}

extension NSTextField {
  override open var focusRingType: NSFocusRingType {
    get {
      return .none
    }
    set {}
  }
}
