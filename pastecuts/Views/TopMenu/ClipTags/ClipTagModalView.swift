import SwiftUI

// Color selection component (rounded rectangle instead of circle)
struct ColorSelectionView: View {
  let color: Color
  let isSelected: Bool
  let colorScheme: ColorScheme
  let action: () -> Void
  
  var body: some View {
    RoundedRectangle(cornerRadius: 8)
      .fill(color)
      .frame(width: 24, height: 24)
      .overlay(
        RoundedRectangle(cornerRadius: 8)
          .strokeBorder(isSelected ? Color.white : Color.clear, lineWidth: 2)
      )
      .overlay(
        RoundedRectangle(cornerRadius: 8)
          .strokeBorder(colorScheme == .dark ? Color.white.opacity(0.2) : Color.black.opacity(0.1), lineWidth: 1)
      )
      .shadow(color: isSelected ? color.opacity(0.5) : Color.clear, radius: 4, x: 0, y: 0)
      .scaleEffect(isSelected ? 1.1 : 1.0)
      .animation(.spring(response: 0.3), value: isSelected)
      .onTapGesture(perform: action)
      .contentShape(Rectangle())
      .accessibilityLabel("Color option")
  }
}


struct ClipTagModalView: View {
  @Binding var isPresented: Bool
  var isAdding: Bool // True for adding, false for editing
  var clipTagToEdit: ClipTag? // The tag to edit, nil if adding

  @State private var clipTagName: String = ""
  @State private var clipTagColor: Color = .blue
  @State private var isNameFocused: Bool = false
  @FocusState private var nameFieldFocused: Bool
  @State var appState = AppState.shared
  @Environment(\.colorScheme) private var colorScheme
  private var clipTagViewModel = ClipTagViewModel.shared

  private let colors: [Color] = [
    .blue, .red, .green, .orange, .purple, .pink, .yellow, .gray,
    .indigo, .mint, .teal, .cyan, .brown
  ]

  init(isPresented: Binding<Bool>, isAdding: Bool, clipTagToEdit: ClipTag?) {
    self._isPresented = isPresented
    self.isAdding = isAdding
    self.clipTagToEdit = clipTagToEdit
  }

  var body: some View {
    VStack(spacing: 0) {
      // Header
      HStack {
        Text(isAdding ? "添加新标签" : "编辑标签")
          .font(.system(size: 14, weight: .medium))
          .foregroundColor(.primary)
        Spacer()
        
        Button {
          isPresented = false
        } label: {
          Image(systemName: "xmark.circle.fill")
            .font(.system(size: 20))
            .foregroundColor(.secondary)
            .symbolRenderingMode(.hierarchical)
        }
        .buttonStyle(.plain)
      }
      .padding(.bottom, 10)
      
      // first divider color is black
      Divider().foregroundColor(colorScheme == .dark ? .black : .gray)
      Divider().foregroundColor(colorScheme == .dark ? .gray : .black).padding(.bottom, 14)
      
      // Name field section
        TextField("输入标签名称", text: $clipTagName)
          .textFieldStyle(.plain)
          .font(.system(size: 14))
          .padding(.horizontal, 12)
          .frame(height: 44) // Increased height
          .frame(maxWidth: .infinity)
          .background(
            RoundedRectangle(cornerRadius: 8)
              .strokeBorder(colorScheme == .dark ? Color.white.opacity(0.15) : Color.black.opacity(0.1), lineWidth: 1)
          )
          .focused($nameFieldFocused)
          .onChange(of: nameFieldFocused) { oldValue, newValue in
            isNameFocused = newValue
          }
          .submitLabel(.done)
      
      // Color selection section
      LazyVGrid(columns: [GridItem(.adaptive(minimum: 40), spacing: 12)], spacing: 12) {
        ForEach(colors, id: \.self) { color in
          ColorSelectionView(color: color, isSelected: color == clipTagColor, colorScheme: colorScheme, action: { clipTagColor = color })
        }
      }
      .padding(.vertical, 16)
      
      // Preview section
      HStack(spacing: 8) {
        Circle()
          .fill(clipTagColor)
          .frame(width: 8, height: 8)
        
        Text(clipTagName.isEmpty ? "标签预览" : clipTagName)
          .font(.system(size: 13, weight: .medium))
          .foregroundColor(.primary)
          .lineLimit(1)
      }
      .padding(.horizontal, 12)
      .padding(.vertical, 6)
      .background(
        RoundedRectangle(cornerRadius: 16)
          .fill(Color("ActiveBg"))
      )
      .frame(height: 28)
      .fixedSize(horizontal: true, vertical: false)
      .padding(.bottom, 16)
      
      // Action buttons
      Button(isAdding ? "点击添加" : "更新") {
        if !clipTagName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
          if isAdding {
            clipTagViewModel.addClipTag(name: clipTagName, colorHex: clipTagColor.toHex())
          } else if let clipTagToEdit = clipTagToEdit {
            // clipTagToEdit.name = clipTagName
            // clipTagToEdit.colorHex = clipTagColor.toHex() ?? "#0000FF"
            clipTagViewModel.updateClipTag(clipTagToEdit, name: clipTagName, colorHex: clipTagColor.toHex() ?? "#0000FF")
            appState.selectedClipTagId = clipTagToEdit.id
          }
          isPresented = false
        }
      }
      .keyboardShortcut(.return, modifiers: [])
      .frame(height: 40)
      .frame(maxWidth: .infinity)
      .background(
        RoundedRectangle(cornerRadius: 8)
          .fill(clipTagName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? Color.blue.opacity(0.3) : Color.blue)
      )
      .foregroundColor(.primary)
      .buttonStyle(.plain)
      .disabled(clipTagName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
    }
    .onAppear {
      if !isAdding, let clipTag = clipTagToEdit {
        clipTagName = clipTag.name
        clipTagColor = Color(hex: clipTag.colorHex) ?? .blue
      } else {
        clipTagName = ""
        if !colors.contains(clipTagColor) {
          clipTagColor = colors.first ?? .blue
        }
      }
      // Auto-focus the name field when the view appears
      DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) {
        nameFieldFocused = true
      }
    }
    .padding(14)
    .background(
      RoundedRectangle(cornerRadius: 16)
        .fill(colorScheme == .dark ? 
              Material.ultraThickMaterial : 
              Material.regularMaterial)
        .shadow(color: Color.black.opacity(colorScheme == .dark ? 0.5 : 0.2), 
                radius: 20, x: 0, y: 10)
    )
    .frame(width: 360)
    .transition(.opacity.combined(with: .scale(scale: 0.95)))
  }
}
