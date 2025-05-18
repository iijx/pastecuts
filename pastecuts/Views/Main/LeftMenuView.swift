import SwiftUI
import AppKit  // 添加 AppKit 导入
import SVGView


// 添加分类枚举
enum ClipboardType {
    case text, image, link, color, file
}

struct LeftMenuView: View {
    @State private var isCollapsed: Bool = true
    @State private var inputText: String = ""
    @State private var selectedTab: ClipboardType = .text

    var body: some View {
        VStack(spacing: 0) {
            IconFolderBtn(isCollapsed: $isCollapsed)
                .padding(.vertical, 20)
            
            VStack(spacing: 16) {
                ForEach([
                    (ClipboardType.text, "text.alignleft", "文本"),
                    (ClipboardType.image, "photo", "图片"),
                    (ClipboardType.link, "link", "链接"),
                    (ClipboardType.color, "circle.grid.cross", "颜色"),
                    (ClipboardType.file, "doc", "文件")
                ], id: \.0) { type, icon, title in
                    TabButton(
                        type: type,
                        icon: icon,
                        title: title,
                        selectedTab: $selectedTab,
                        isCollapsed: isCollapsed
                    )
                }
            }
            .padding(.top, 2)
            Spacer()
        }
        .padding(.horizontal, 16)
        .frame(width: isCollapsed ? 54 : 110)
        .frame(maxHeight: .infinity)
        .background(Color.clear)
        .animation(.easeInOut(duration: 0.2), value: isCollapsed)
    }
}

// 在 TabButton 中调整文本大小和间距
struct TabButton: View {
    let type: ClipboardType
    let icon: String
    let title: String
    @Binding var selectedTab: ClipboardType
    let isCollapsed: Bool
    @State private var isHovered: Bool = false
    
    var body: some View {
        Button(action: {
            withAnimation(.easeInOut(duration: 0.2)) {
                selectedTab = type
            }
        }) {
            HStack(spacing: 8) {  // 减小间距
                Image(systemName: icon)
                    .font(.system(size: 14, weight: .medium))
                    .frame(width: 16, height: 16)
                
                if !isCollapsed {
                    Text(title)
                        .font(.system(size: 11))  // 稍微减小字体
                        .foregroundColor(.primary)
                    Spacer()
                }
            }
            .padding(.vertical, 6)
            .padding(.horizontal, isCollapsed ? 8 : 8)  // 统一水平内边距
            .frame(maxWidth: .infinity)
            .background(
                RoundedRectangle(cornerRadius: 6)
                    .stroke(selectedTab == type ? Color.accentColor : Color.clear, lineWidth: 1)
                    .background(
                        RoundedRectangle(cornerRadius: 6)
                            .fill(
                                selectedTab == type ? 
                                Color.accentColor.opacity(0.1) : 
                                (isHovered ? Color.white.opacity(0.05) : Color.clear)
                            )
                    )
            )
            .foregroundColor(selectedTab == type ? Color.accentColor : (isHovered ? .primary : .secondary))
        }
        .padding(0)
        .buttonStyle(PlainButtonStyle())
        .onHover { hovering in
            withAnimation(.easeOut(duration: 0.1)) {
                isHovered = hovering
            }
        }
    }
}

struct IconFolderBtn: View {
    @Binding var isCollapsed: Bool
    @State private var isHovered: Bool = false 

    var body: some View {
        Button(action: {
            withAnimation(.easeInOut(duration: 0.2)) {
                isCollapsed.toggle()
            }
        }) {
            Image(systemName: "chevron.left")
                .font(.system(size: 11, weight: .medium))
                .rotationEffect(.degrees(isCollapsed ? 180 : 0))
                .frame(width: 24, height: 24)
                .foregroundColor(isHovered ? .primary : .secondary)
                .background(
                    Circle()
                        .stroke(Color.secondary.opacity(0.2), lineWidth: 1)
                        .background(
                            Circle()
                                .fill(isHovered ? Color.white.opacity(0.05) : Color.clear)
                        )
                )
        }
        .buttonStyle(PlainButtonStyle())
        .frame(maxWidth: .infinity)
        .onHover { hovering in
            withAnimation(.easeOut(duration: 0.1)) {
                isHovered = hovering
            }
        }
    }
}


