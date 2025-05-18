import SwiftUI
import AppKit  // 添加 AppKit 导入
import SVGView

struct IconSvgView: View {
    let path: String
    var body: some View {
        if let url = Bundle.main.url(forResource: path, withExtension: "svg") {
            SVGView(contentsOf: url)
                
        } else {
            Text("SVG 文件未找到").foregroundColor(.red)
        }
    }
}
