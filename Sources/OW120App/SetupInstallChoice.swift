import SwiftUI

struct SetupInstallChoice: View {
    let title: String
    let detail: String
    let symbol: String
    let selected: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(alignment: .top, spacing: 16) {
                Image(systemName: symbol).font(.system(size: 22, weight: .medium))
                    .frame(width: 28).padding(.top, 2).accessibilityHidden(true)
                VStack(alignment: .leading, spacing: 6) {
                    Text(title).font(LauncherTheme.uiFont(17, weight: .semibold))
                    Text(detail).font(LauncherTheme.uiFont(13)).foregroundStyle(LauncherTheme.muted)
                        .fixedSize(horizontal: false, vertical: true)
                }
                Spacer(minLength: 8)
                Image(systemName: selected ? "checkmark.circle.fill" : "circle")
                    .font(.system(size: 21)).accessibilityHidden(true)
            }
            .foregroundStyle(selected ? LauncherTheme.blue : LauncherTheme.muted)
            .padding(.vertical, 20).padding(.horizontal, 4)
            .frame(maxWidth: .infinity, alignment: .leading)
            .contentShape(Rectangle())
            .overlay(alignment: .bottom) {
                Rectangle().fill(selected ? LauncherTheme.blue : LauncherTheme.rule).frame(height: selected ? 2 : 1)
            }
        }
        .buttonStyle(.plain)
        .accessibilityLabel(title)
        .accessibilityValue(selected ? "已选择" : "未选择")
        .accessibilityAddTraits(selected ? [.isSelected] : [])
    }
}
