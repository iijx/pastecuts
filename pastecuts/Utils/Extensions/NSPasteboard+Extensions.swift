//
//  NSPasteboard+Extensions.swift
//  pastecuts
//
//  Created by huan li on 2025/1/30.
//

import AppKit

// 定义自定义的 NSPasteboard.PasteboardType
extension NSPasteboard.PasteboardType {
    static let customType = NSPasteboard.PasteboardType("com.yourapp.pastecuts.customType")
}

extension NSPasteboard.PasteboardType {
    static let fileURL = NSPasteboard.PasteboardType("public.file-url")
    static let fileURLs = NSPasteboard.PasteboardType("public.file-urls")
}

extension NSPasteboard {
    /// 清除剪贴板内容并设置字符串
    func setString(_ string: String) -> Bool {
        self.clearContents()
        return self.setString(string, forType: .string)
    }
    
    /// 清除剪贴板内容并设置图片
    func setImage(_ image: NSImage) -> Bool {
        self.clearContents()
        return self.writeObjects([image])
    }
    
    /// 清除剪贴板内容并设置文件URL
    func setFileURL(_ url: URL) -> Bool {
        self.clearContents()
        return self.writeObjects([url as NSURL])
    }
    
    /// 清除剪贴板内容并设置多个文件URL
    func setFileURLs(_ urls: [URL]) -> Bool {
        self.clearContents()
        return self.writeObjects(urls as [NSURL])
    }
}