//
//  ContentView.swift
//  pastecuts
//
//  Created by huan li on 2025/1/30.
//

import SwiftUI

struct ContentView: View {
    // MARK: - 属性
    
    @StateObject private var clipboardViewModel = ClipboardViewModel.shared
    @StateObject private var tagViewModel = TagViewModel.shared
    
    @State private var searchText: String = ""
    @State private var selectedTagId: UUID? = nil
    
    // MARK: - 视图
    
    var body: some View {
        HStack(spacing: 0) {
            // 左侧菜单
            LeftMenuView(
                selectedTagId: $selectedTagId,
                onTagSelected: { tagId in
                    selectedTagId = tagId
                    clipboardViewModel.filterItems(searchText: searchText, tagId: tagId)
                }
            )
            
            // 主内容区域
            VStack(spacing: 0) {
                // 顶部菜单
                TopMenuView(
                    searchText: $searchText,
                    onSearchChanged: { newText in
                        clipboardViewModel.filterItems(searchText: newText, tagId: selectedTagId)
                    }
                )
                .frame(maxWidth: .infinity)
                .padding(.vertical, 16)
                
                // 主内容视图
                MainContentView(
                    items: clipboardViewModel.filteredItems,
                    selectedItemId: $clipboardViewModel.selectedItemId,
                    onItemSelected: { id in
                        clipboardViewModel.selectedItemId = id
                    },
                    onItemCopy: { id in
                        clipboardViewModel.copyItem(withId: id)
                    },
                    onItemPaste: { id in
                        clipboardViewModel.pasteItem(withId: id)
                    },
                    onItemPasteAsPlainText: { id in
                        clipboardViewModel.pasteItemAsPlainText(withId: id)
                    },
                    onItemMove: { id, tagId in
                        clipboardViewModel.moveItem(withId: id, toTag: tagId)
                    },
                    onItemDelete: { id in
                        clipboardViewModel.removeItem(withId: id)
                    }
                )
                .frame(maxHeight: .infinity)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .padding(EdgeInsets(top: 0, leading: 0, bottom: 16, trailing: 0))
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .onAppear {
            // 初始化加载
            tagViewModel.loadTags()
            selectedTagId = tagViewModel.tags.first?.id
        }
    }
}

#Preview {
    ContentView()
}