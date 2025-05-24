import SwiftUI
import AppKit

struct VisualEffectView: NSViewRepresentable {
    var material: NSVisualEffectView.Material
    var blendingMode: NSVisualEffectView.BlendingMode
    var state: NSVisualEffectView.State = .active // Default to active state

    func makeNSView(context: Context) -> NSVisualEffectView {
        let view = NSVisualEffectView()
        view.material = material
        view.blendingMode = blendingMode
        view.state = state
        // Optional: For a more subtle effect, you might want to adjust the mask image or other properties.
        // For a very subtle effect, ensure the view behind this has some transparency or varied colors.
        return view
    }

    func updateNSView(_ nsView: NSVisualEffectView, context: Context) {
        nsView.material = material
        nsView.blendingMode = blendingMode
        nsView.state = state
    }
}

// Example Usage (can be placed in any SwiftUI view):
/*
YourView()
    .background(
        VisualEffectView(material: .hudWindow, blendingMode: .behindWindow)
    )
*/
