import AppKit
import SwiftUI

struct TopMenuView: View {
  @State private var isCollapsed: Bool = true
  @State var appState = AppState.shared
  @Environment(\.colorScheme) private var colorScheme

  private var clipTypeView: some View {
    ClipTypeView()
  }

  var body: some View {
    HStack(spacing: 10) {
      clipTypeView
        .layoutPriority(0)

      SearchBar(
        searchText: $appState.searchText
      )
      .layoutPriority(1)

      ClipTagBarView()
        .layoutPriority(0)

      AgentActionView()
        .layoutPriority(0)
    }
    .padding(.horizontal, 8)
    .frame(maxWidth: .infinity)
    .frame(height: 54)
    .glassPanel(
      RoundedRectangle(cornerRadius: PastecutsTheme.panelCorner, style: .continuous),
      tintOpacity: 0.85,
      shadowRadius: 16,
      shadowY: 6
    )
    .padding(.horizontal, 16)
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
