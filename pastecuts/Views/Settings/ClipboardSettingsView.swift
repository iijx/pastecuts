import SwiftUI

struct ClipboardSettingsView: View {
  @AppStorage("maxRetentionDays") private var maxRetentionDays = 30
  @State private var clipViewModel = ClipViewModel.shared
  @State private var showFirstAlert = false
  @State private var isCleaningExpired = false
  @Environment(\.colorScheme) private var colorScheme

  // 定义非线性的时间选项
  private let retentionOptions: [(days: Int, label: String)] = [
    (1, "1天"),
    (3, "3天"),
    (7, "7天"),
    (30, "1个月"),
    (90, "3个月"),
    (180, "6个月"),
    (365, "1年"),
  ]

  // 需要显示竖线的索引位置
  private let tickMarkIndices: [Int] = [0, 10, 13] // 对应1天、1个月、1年

  // 获取当前选中的索引
  private var selectedIndex: Int {
    retentionOptions.firstIndex { $0.days == maxRetentionDays } ?? 0
  }

  // 获取当前选中的标签
  private var selectedLabel: String {
    retentionOptions[selectedIndex].label
  }

  var body: some View {
    ScrollView {
      VStack(alignment: .leading, spacing: 0) {
        Text("剪贴板")
          .font(.system(size: 22, weight: .semibold))
          .padding(.bottom, 18)
          .padding(.horizontal, 20)

        VStack(spacing: 0) {
          SettingRowWithDivider(title: "", isLast: false) {
            VStack(alignment: .trailing, spacing: 12) {
              HStack {
                Text("历史保存时长")
                  .font(.system(size: 14, weight: .medium))
                Spacer()
                // 显示当前选中的值
                Text(selectedLabel)
                  .font(.system(size: 18, weight: .semibold))
                  .foregroundColor(.accentColor)
              }

              // 滑块和竖线标记的组合
              ZStack {
                // 滑块
                Slider(
                  value: Binding(
                    get: { Double(selectedIndex) },
                    set: { newValue in
                      let index = Int(newValue.rounded())
                      if index < retentionOptions.count {
                        maxRetentionDays = retentionOptions[index].days
                        // 设置改变后立即清理过期数据
                        Task {
                          await clipViewModel.cleanupExpiredItems()
                        }
                      }
                    }
                  ),
                  in: 0 ... Double(retentionOptions.count - 1),
                  step: 1
                )
                .accentColor(.blue)

                // 竖线标记
                GeometryReader { geometry in
                  HStack(spacing: 0) {
                    ForEach(0 ..< retentionOptions.count, id: \.self) { index in
                      let shouldShowTick = tickMarkIndices.contains(index)
                      let position = CGFloat(index) / CGFloat(retentionOptions.count - 1)

                      if shouldShowTick {
                        Rectangle()
                          .fill(PastecutsTheme.hairline(colorScheme))
                          .frame(width: 1, height: 8)
                          .position(x: position * geometry.size.width, y: geometry.size.height / 2)
                      }
                    }
                  }
                }
                .frame(height: 20)
                .allowsHitTesting(false) // 不影响滑块的交互
              }

              // 显示范围标签
              HStack {
                Text("天")
                  .font(.caption)
                  .foregroundColor(PastecutsTheme.secondaryText(colorScheme))
                Spacer()
                Text("月")
                  .font(.caption)
                  .foregroundColor(PastecutsTheme.secondaryText(colorScheme))
                Spacer()
                Text("年")
                  .font(.caption)
                  .foregroundColor(PastecutsTheme.secondaryText(colorScheme))
              }
              
              // 说明文字
              Text("超过设定时长的剪贴板记录将被自动删除")
                .font(.caption)
                .foregroundColor(PastecutsTheme.secondaryText(colorScheme))
                .padding(.top, 4)
            }
          }

          SettingRowWithDivider(title: "清理过期记录", isLast: false) {
            Button(isCleaningExpired ? "清理中..." : "立即清理") {
              isCleaningExpired = true
              Task {
                await clipViewModel.cleanupExpiredItems()
                isCleaningExpired = false
                ToastManager.shared.showToast(message: "已清理过期记录")
              }
            }
            .buttonStyle(.bordered)
            .disabled(isCleaningExpired)
          }
          
          SettingRowWithDivider(title: "清空剪贴板历史", isLast: true) {
            Button("清空", role: .destructive) {
              showFirstAlert = true
            }
            .buttonStyle(.bordered)
          }
        }
        .glassPanel(
          RoundedRectangle(cornerRadius: PastecutsTheme.cardCorner, style: .continuous),
          tintOpacity: 0.72,
          shadowRadius: 10,
          shadowY: 4
        )
        .padding(.horizontal, 20)
        .alert("确认清空", isPresented: $showFirstAlert) {
          Button("取消", role: .cancel) { }
          Button("继续", role: .destructive) {
            Task {
              await clipViewModel.clearAllItems()
            }
          }
        } message: {
          Text("此操作将删除所有剪贴板历史记录，包括已同步到iCloud的数据。此操作不可撤销。")
        }

        Spacer()
      }
      .padding(.vertical, 20)
    }
  }
}

#if DEBUG
  struct ClipboardSettingsView_Previews: PreviewProvider {
    static var previews: some View {
      ClipboardSettingsView()
    }
  }
#endif
