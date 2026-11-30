import SwiftUI

struct SetupStepTile: View {
    let step: SetupStep
    let current: SetupStep
    let compact: Bool

    private var selected: Bool { step == current }
    private var complete: Bool { step.rawValue < current.rawValue }

    var body: some View {
        VStack(alignment: .leading, spacing: 7) {
            HStack(alignment: .center, spacing: 4) {
                GameDisplayText(text: String(format: "%02d", step.rawValue + 1), size: compact ? 19 : 23, spacing: 0.5)
                    .foregroundStyle(selected ? LauncherTheme.accent : complete ? LauncherTheme.blue : LauncherTheme.muted.opacity(0.75))
                Spacer(minLength: 0)
                if complete {
                    Image(systemName: "checkmark").font(.system(size: 10, weight: .semibold))
                        .foregroundStyle(LauncherTheme.blue)
                } else if selected {
                    Capsule().fill(LauncherTheme.accent).frame(width: compact ? 10 : 16, height: 3)
                }
            }
            Text(step.title)
                .font(LauncherTheme.chineseHeading(compact ? 14 : 17))
                .foregroundStyle(selected ? LauncherTheme.surface : complete ? LauncherTheme.blue : LauncherTheme.muted)
                .lineLimit(1)
        }
        .padding(.horizontal, compact ? 12 : 16)
        .padding(.vertical, 12)
        .frame(maxWidth: .infinity, minHeight: compact ? 66 : 76, alignment: .leading)
        .background(selected ? LauncherTheme.sidebar : complete ? LauncherTheme.blue.opacity(0.10) : LauncherTheme.surface.opacity(0.48), in: RoundedTacticalPanel())
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("第 \(step.rawValue + 1) 步，\(step.title)")
        .accessibilityValue(selected ? "当前步骤" : complete ? "已完成" : "待进行")
    }
}
