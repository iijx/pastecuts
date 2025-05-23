import SwiftUI

class AppState: ObservableObject {
    static let shared = AppState()
    
    @Published var tags: [Tag] = [Tag(name: "全部", color: .blue)]
    @Published var editingTagId: UUID? = nil
    @Published var currentEditingTagName: String = ""
    @Published var selectedTagId: UUID? = nil
    
    // 添加缺少的属性
    @Published var isEditingTag: Bool = false
    @Published var editingTag: Tag? = nil
    @Published var tagToDelete: Tag? = nil
    @Published var showingDeleteConfirmation: Bool = false
    
    private init() {}
}