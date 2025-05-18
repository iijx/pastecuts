import SwiftUI

class AppState: ObservableObject {
    static let shared = AppState()
    
    @Published var tags: [Tag] = [Tag(name: "全部", color: .blue)]
    @Published var editingTagId: UUID? = nil
    @Published var selectedTagId: UUID? = nil
    
    private init() {}
}