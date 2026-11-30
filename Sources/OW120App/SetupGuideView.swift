import SwiftUI
import OW120Core

enum SetupStep: Int, CaseIterable {
    case device, source, profile, install, client, done
    var title: String { ["检查设备", "安装方式", "启动设置", "安装组件", "安装战网", "进入游戏"][rawValue] }
    var symbol: String { ["desktopcomputer", "arrow.down.to.line", "slider.horizontal.3", "shippingbox", "app.badge", "checkmark.seal"][rawValue] }
}

struct SetupGuideView<Settings: View>: View {
    @Bindable var model: LauncherModel
    let compact: Bool
    @ViewBuilder var settings: Settings

    var body: some View {
        VStack(alignment: .leading, spacing: compact ? 20 : 28) {
            HStack(alignment: .firstTextBaseline) {
                VStack(alignment: .leading, spacing: 8) {
                    Text("首次启动 / SETUP").font(LauncherTheme.uiFont(11, weight: .semibold))
                        .tracking(2).foregroundStyle(LauncherTheme.muted)
                    Text("安装引导").font(LauncherTheme.chineseHeading(compact ? 30 : 36))
                        .accessibilityAddTraits(.isHeader)
                }
                Spacer(minLength: 8)
                Button(model.setupStep == .done ? "进入启动台" : "稍后设置", action: model.dismissSetup)
                    .buttonStyle(OverButtonStyle(kind: .quiet)).disabled(model.busy)
            }
            steps
            // Header, step tiles and footer keep the same anchors for every step.
            ScrollView {
                VStack(alignment: .leading, spacing: 24) {
                if let issue = model.startupIssue {
                    Label(issue.title, systemImage: "exclamationmark.triangle")
                        .foregroundStyle(LauncherTheme.accent)
                    Text(issue.detail).font(LauncherTheme.uiFont(13)).textSelection(.enabled)
                }
                if let error = model.error {
                    Label("操作未完成", systemImage: "exclamationmark.triangle")
                        .foregroundStyle(LauncherTheme.accent)
                    Text(error).font(LauncherTheme.uiFont(13)).textSelection(.enabled)
                }
                HStack(alignment: .center, spacing: 16) {
                    Image(systemName: model.setupStep.symbol)
                        .font(.system(size: compact ? 24 : 30, weight: .light))
                        .foregroundStyle(LauncherTheme.blue).frame(width: compact ? 32 : 44)
                        .accessibilityHidden(true)
                    VStack(alignment: .leading, spacing: 6) {
                        Text("步骤 \(model.setupStep.rawValue + 1) / \(SetupStep.allCases.count)")
                            .font(LauncherTheme.uiFont(11, weight: .semibold)).foregroundStyle(LauncherTheme.muted)
                        Text(model.setupStep.title).font(LauncherTheme.chineseHeading(compact ? 26 : 30))
                            .accessibilityAddTraits(.isHeader)
                    }
                }
                Group {
                    switch model.setupStep {
                    case .device: device
                    case .source: source
                    case .profile:
                        settings
                        Text("设置保存到独立环境，安装后仍可调整。目标帧率不等于实测帧率。")
                            .font(LauncherTheme.uiFont(12)).foregroundStyle(LauncherTheme.muted)
                    case .install: install
                    case .client: client
                    case .done: complete
                    }
                }
            }
                .padding(.vertical, compact ? 4 : 8)
                .frame(maxWidth: .infinity, alignment: .topLeading)
            }
            .scrollIndicators(.automatic)
            .id(model.setupStep) // Each new step starts at the top of the content slot.
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
            controls
        }
        .accessibilityIdentifier("setupGuide")
    }

    private var steps: some View {
        HStack(spacing: compact ? 5 : 8) {
            ForEach(SetupStep.allCases, id: \.rawValue) { step in
                SetupStepTile(step: step, current: model.setupStep, compact: compact)
            }
        }
    }

    private var device: some View {
        VStack(alignment: .leading, spacing: 14) {
            detail("设备", model.machine.map { "\($0.chip) · \($0.memoryGB) GB" } ?? "正在检查…")
            detail("系统", model.machine?.macOS ?? "正在检查…")
            detail("支持平台", "Apple Silicon · macOS 14+")
            if let version = Bundle.main.object(forInfoDictionaryKey: "OverLaunchReleaseVersion") as? String { detail("当前版本", version) }
            if bundledFileExists("soju-engine-v1.5.tar.xz") { detail("包内 Wine", "已识别 · 无需下载") }
            if bundledFileExists("Battle.net-Setup.exe") { detail("包内战网安装器", "已识别") }
            if bundledFileExists("GameFiles/Overwatch/_retail_/Overwatch.exe") { detail("包内守望先锋", "已识别 · 首次准备时自动导入") }
            detail("Rosetta 2", model.setupDevice.map { $0.rosettaReady ? "已就绪" : "需要安装" } ?? "正在检查…")
            if let free = model.setupDevice?.availableGB { detail("可用空间", "\(free) GB") }
            if model.setupDevice?.supported == false { Text("此设备不在当前支持范围内。").foregroundStyle(LauncherTheme.accent) }
            if model.setupDevice?.rosettaReady == false {
                Link("查看 Apple 的 Rosetta 安装说明", destination: URL(string: "https://support.apple.com/zh-cn/102527")!)
                Button("重新检查", action: model.openSetup).buttonStyle(OverButtonStyle(kind: .quiet))
            }
            if let free = model.setupDevice?.availableGB, free < 5 {
                Text("运行组件需要额外空间，请释放磁盘空间后继续。").foregroundStyle(LauncherTheme.accent)
            }
            Text("无需商业 CrossOver 授权。原有游戏和容器不会因全新安装而删除。")
                .font(LauncherTheme.uiFont(13)).foregroundStyle(LauncherTheme.muted)
        }.font(LauncherTheme.uiFont(13))
    }

    private var source: some View {
        VStack(alignment: .leading, spacing: 4) {
            SetupInstallChoice(title: "全新安装战网与游戏", detail: "准备独立环境，从引导中安装国服战网并登录。", symbol: "arrow.down.to.line", selected: model.freshInstall) { model.freshInstall = true }
            SetupInstallChoice(title: "导入已有游戏容器", detail: "复用包含战网和守望先锋的完整 Windows 容器，原安装保留。", symbol: "folder", selected: !model.freshInstall) { model.freshInstall = false }
            if !model.freshInstall {
                VStack(alignment: .leading, spacing: 12) {
                    HStack {
                        Text(model.sourceBottle?.lastPathComponent ?? "尚未选择").font(LauncherTheme.uiFont(15, weight: .semibold))
                        Spacer(minLength: 8)
                        Button("选择游戏目录…", action: model.chooseBottle).buttonStyle(OverButtonStyle())
                    }
                    if let selection = model.sourceBottle {
                        Text(selection.path).font(LauncherTheme.uiFont(12)).foregroundStyle(LauncherTheme.muted)
                            .textSelection(.enabled).fixedSize(horizontal: false, vertical: true)
                    }
                    if let assessment = model.importAssessment {
                        Label(assessment.issue ?? "已找到战网和游戏，可以导入。", systemImage: assessment.canProceed ? "checkmark.circle" : "exclamationmark.triangle")
                            .font(LauncherTheme.uiFont(13)).foregroundStyle(assessment.canProceed ? LauncherTheme.success : LauncherTheme.accent)
                    }
                    Text("选择包含 drive_c 的容器或 drive_c 本身；导入前退出源战网与游戏。")
                        .font(LauncherTheme.uiFont(12)).foregroundStyle(LauncherTheme.muted)
                }.padding(.top, 16)
            }
        }
    }

    private var install: some View {
        VStack(alignment: .leading, spacing: 18) {
            Text(bundledFileExists("soju-engine-v1.5.tar.xz") ? "校验并解压包内 Wine，再准备独立运行环境。" : "下载并校验约 367 MB 的 Wine 组件，再准备独立运行环境。")
                .fixedSize(horizontal: false, vertical: true)
            if model.busy {
                SetupProgressView(status: model.status, download: model.downloadProgress)
            } else if model.error == nil {
                Label("准备就绪后，点击下方“开始安装”。", systemImage: "arrow.down.circle")
                    .foregroundStyle(LauncherTheme.muted)
            } else {
                Label("安装未完成，可以重试。现有游戏仍然保留。", systemImage: "exclamationmark.circle")
                    .foregroundStyle(LauncherTheme.accent)
            }
            HStack(spacing: 8) {
                Image(systemName: "lock.shield").accessibilityHidden(true)
                Text("下载校验 → 准备独立环境 → 安装图形组件")
            }.font(LauncherTheme.uiFont(12)).foregroundStyle(LauncherTheme.muted)
        }.font(LauncherTheme.uiFont(14))
    }

    private var client: some View {
        VStack(alignment: .leading, spacing: 18) {
            Text("下载官方国服战网安装器，并在弹出的官方窗口完成安装。请保留默认安装路径。")
                .fixedSize(horizontal: false, vertical: true)
            if model.busy {
                SetupProgressView(status: model.status, download: model.downloadProgress)
            } else {
                Label(model.battleNetInstalled ? "已检测到战网客户端" : "独立环境已就绪，下一步安装战网", systemImage: model.battleNetInstalled ? "checkmark.circle" : "arrow.down.circle")
                    .foregroundStyle(model.battleNetInstalled ? LauncherTheme.success : LauncherTheme.muted)
                if model.running {
                    Text("请在官方窗口完成安装，再返回检查结果。")
                        .font(LauncherTheme.uiFont(13)).foregroundStyle(LauncherTheme.muted)
                }
            }
            ViewThatFits(in: .horizontal) {
                HStack(spacing: 16) { clientButtons }
                VStack(alignment: .leading, spacing: 12) { clientButtons }
            }
            if model.running {
                Button("停止安装器与战网后重试") { model.showStopConfirmation = true }
                    .buttonStyle(OverButtonStyle(kind: .quiet)).disabled(model.busy)
            }
            Text("登录、验证码、许可确认由你在官方战网完成。下载失败可重试，不会重建已完成的环境。")
                .font(LauncherTheme.uiFont(12)).foregroundStyle(LauncherTheme.muted)
        }.font(LauncherTheme.uiFont(14))
    }

    @ViewBuilder private var clientButtons: some View {
        Button("下载并运行战网安装器", action: model.installBattleNet)
            .buttonStyle(OverButtonStyle(kind: .primary)).disabled(model.busy || model.running)
        Button("检查战网安装结果", action: model.checkBattleNetInstallation)
            .buttonStyle(OverButtonStyle()).disabled(model.busy)
    }

    private var complete: some View {
        VStack(alignment: .leading, spacing: 18) {
            Label("独立环境已就绪", systemImage: "checkmark.circle.fill")
                .font(LauncherTheme.uiFont(18, weight: .semibold)).foregroundStyle(LauncherTheme.success)
            LaunchProfileStrip(mode: model.savedProfile.selectedConfigurationMode.title,
                               output: model.savedProfile.borderless && model.savedProfile.disableRetina ? "跟随桌面" : "\(model.savedProfile.width) × \(model.savedProfile.height)",
                               render: "\(model.savedProfile.effectiveRenderScale)%", target: "\(model.savedProfile.targetFPS) FPS")
            Text("打开国服战网并登录，安装或定位守望先锋，再点击“进入游戏”。游戏请保留默认安装路径。")
                .font(LauncherTheme.uiFont(13)).foregroundStyle(LauncherTheme.muted)
            Button("打开国服战网") { model.dismissSetup(); model.launch() }
                .buttonStyle(OverButtonStyle(kind: .primary)).disabled(model.busy || model.running)
        }
    }

    private var controls: some View {
        HStack {
            if model.setupStep != .device && model.setupStep != .done && model.setupStep != .client {
                Button("上一步", action: previousStep).buttonStyle(OverButtonStyle(kind: .quiet)).disabled(model.busy)
            }
            Spacer()
            if model.setupStep != .done && model.setupStep != .client {
                Button(model.setupStep == .install ? model.busy ? "正在准备…" : model.error == nil ? "开始安装" : "重试安装" : "下一步", action: advance)
                    .buttonStyle(OverButtonStyle(kind: .primary)).disabled(!canContinue || model.busy)
                    .accessibilityIdentifier("setupNext")
            }
        }
        .frame(height: 48, alignment: .center)
        .padding(.top, 18)
        .overlay(alignment: .top) { Rectangle().fill(LauncherTheme.rule).frame(height: 1) }
    }
    private func previousStep() { model.setupStep = SetupStep(rawValue: model.setupStep.rawValue - 1) ?? .device }
    private func advance() {
        model.error = nil
        if model.setupStep == .install { model.guidedInstall() }
        else { model.setupStep = SetupStep(rawValue: model.setupStep.rawValue + 1) ?? .install }
    }
    private var canContinue: Bool {
        switch model.setupStep {
        case .device: model.setupDevice?.canProceed == true
        case .source: model.freshInstall || model.importAssessment?.canProceed == true
        default: model.hasLoaded
        }
    }
    private func bundledFileExists(_ path: String) -> Bool {
        guard let resource = Bundle.main.resourceURL else { return false }
        return FileManager.default.fileExists(atPath: resource.appendingPathComponent(path).path)
    }
    private func detail(_ name: String, _ value: String) -> some View {
        HStack(alignment: .firstTextBaseline) {
            Text(name).foregroundStyle(LauncherTheme.muted)
            Spacer(minLength: 12)
            Text(value).multilineTextAlignment(.trailing)
        }
        .padding(.vertical, 3)
        .accessibilityElement(children: .combine)
    }
}
