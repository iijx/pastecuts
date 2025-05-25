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


struct TagModalView: View {
  @Binding var isPresented: Bool
  var isAdding: Bool // True for adding, false for editing
  var tagToEdit: Tag? // The tag to edit, nil if adding

  @State private var tagName: String = ""
  @State private var tagColor: Color = .blue
  @State private var isNameFocused: Bool = false
  @FocusState private var nameFieldFocused: Bool
  @ObservedObject private var tagViewModel = TagViewModel.shared
  @Environment(\.colorScheme) private var colorScheme

  private let colors: [Color] = [
    .blue, .red, .green, .orange, .purple, .pink, .yellow, .gray,
    .indigo, .mint, .teal, .cyan, .brown
  ]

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
      Divider().padding(.bottom, 14)
      
      // Name field section
        TextField("输入标签名称", text: $tagName)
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
          ColorSelectionView(color: color, isSelected: color == tagColor, colorScheme: colorScheme, action: { tagColor = color })
        }
      }
      .padding(.vertical, 16)
      
      // Preview section
      HStack(spacing: 8) {
        Circle()
          .fill(tagColor)
          .frame(width: 8, height: 8)
        
        Text(tagName.isEmpty ? "标签预览" : tagName)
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
        if !tagName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
          if isAdding {
            let newTag = tagViewModel.addTag(name: tagName, color: tagColor)
            tagViewModel.selectedTagId = newTag.id
          } else if let tagToEdit = tagToEdit {
            tagViewModel.updateTag(id: tagToEdit.id, name: tagName, color: tagColor)
            tagViewModel.selectedTagId = tagToEdit.id
          }
          isPresented = false
        }
      }
      .keyboardShortcut(.return, modifiers: [])
      .frame(height: 40)
      .frame(maxWidth: .infinity)
      .background(
        RoundedRectangle(cornerRadius: 8)
          .fill(tagName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? Color.blue.opacity(0.3) : Color.blue)
      )
      .foregroundColor(.primary)
      .buttonStyle(.plain)
      .disabled(tagName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
    }
    .onAppear {
      if !isAdding, let tag = tagToEdit {
        tagName = tag.name
        tagColor = tag.color
      } else {
        tagName = ""
        if !colors.contains(tagColor) {
          tagColor = colors.first ?? .blue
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
