import SwiftUI
import OW120Core

struct SetupProgressView: View {
    let status: String
    let download: DownloadProgress?

    private var amount: String? {
        guard let download else { return nil }
        let received = ByteCountFormatter.string(fromByteCount: download.receivedBytes, countStyle: .file)
        if let total = download.totalBytes {
            return received + " / " + ByteCountFormatter.string(fromByteCount: total, countStyle: .file)
        }
        return "已下载 " + received + " · 总大小待服务器提供"
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(alignment: .firstTextBaseline, spacing: 16) {
                Text(status).font(LauncherTheme.uiFont(14, weight: .semibold))
                    .fixedSize(horizontal: false, vertical: true).textSelection(.enabled)
                Spacer(minLength: 0)
                if let fraction = download?.fraction {
                    Text(fraction, format: .percent.precision(.fractionLength(0)))
                        .font(LauncherTheme.uiFont(16, weight: .semibold)).monospacedDigit()
                }
            }
            if let fraction = download?.fraction {
                ProgressView(value: fraction).progressViewStyle(.linear)
                    .accessibilityLabel("下载进度")
            } else {
                ProgressView().progressViewStyle(.linear)
                    .accessibilityLabel(download == nil ? "正在处理，请稍候" : "正在下载，大小未知")
            }
            if let amount {
                Text(amount).monospacedDigit()
                    .font(LauncherTheme.uiFont(12)).foregroundStyle(LauncherTheme.muted)
            } else {
                Text("此阶段无法准确计量，完成后会自动进入下一步。")
                    .font(LauncherTheme.uiFont(12)).foregroundStyle(LauncherTheme.muted)
            }
        }
        .tint(LauncherTheme.blue)
        .padding(.vertical, 16)
        .accessibilityIdentifier("setupTransferProgress")
    }
}
