import SwiftUI

struct AgentAction: Identifiable {
    let id = UUID()
    let systemImageName: String
    let name: String // For accessibility or future tooltips
    let action: () -> Void
}

struct AgentActionView: View {
    // Placeholder actions - these will be context-dependent later
    @State private var agentActions: [AgentAction] = [
        AgentAction(systemImageName: "arrow.down.right.and.arrow.up.left", name: "Compress", action: { print("Compress Tapped") }),
        AgentAction(systemImageName: "character.bubble", name: "Translate", action: { print("Translate Tapped") }),
        AgentAction(systemImageName: "text.viewfinder", name: "OCR", action: { print("OCR Tapped") }),
        AgentAction(systemImageName: "eyedropper.halffull", name: "Color Convert", action: { print("Color Convert Tapped") })
        // Add more placeholder actions here
    ]

    // TODO: Later, these actions should be dynamically determined based on the selected clipboard item type.

    var body: some View {
        HStack(spacing: 10) { // Adjust spacing as needed
            ForEach(agentActions) { agentAction in
                Button(action: agentAction.action) {
                    Image(systemName: agentAction.systemImageName)
                        .font(.system(size: 16)) // Adjust icon size
                        .foregroundColor(Color.primary.opacity(0.7)) // Use an adaptive color
                }
                .buttonStyle(PlainButtonStyle()) // Use PlainButtonStyle for a cleaner icon-button look
                .help(agentAction.name) // Tooltip
            }
        }
        .padding(.horizontal, 8) // Add some padding if it's a distinct group
    }
}

#if DEBUG
struct AgentActionView_Previews: PreviewProvider {
    static var previews: some View {
        AgentActionView()
            .padding()
            .background(Color.gray.opacity(0.2))
    }
}
#endif
