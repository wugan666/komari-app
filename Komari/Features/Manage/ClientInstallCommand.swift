import SwiftUI
import UIKit

/// 一键部署指令：移植自 komari-web 的 servers/installCommand.ts、useInstallOptions.ts、InstallOptionFields.tsx。
/// 平台、功能开关与「勾选后才生效」的输入项与网页一致；主控地址使用当前实例的 baseURL。
struct ClientInstallCommandSheet: View {
    let client: KomariClient
    let nodeName: String
    let token: String
    /// 新添加的节点同时展示 Token
    var showsToken: Bool = false

    @Environment(\.dismiss) private var dismiss
    @State private var options = ClientInstallOptions()
    @State private var versionChecked = false
    @State private var copiedCommand = false
    @State private var copiedToken = false

    var body: some View {
        NavigationStack {
            Form {
                if showsToken {
                    Section {
                        HStack {
                            Text(verbatim: token)
                                .font(.system(.footnote, design: .monospaced))
                                .textSelection(.enabled)
                            Spacer(minLength: 8)
                            Button {
                                UIPasteboard.general.string = token
                                copiedToken = true
                            } label: {
                                Image(systemName: copiedToken ? "checkmark" : "doc.on.doc")
                            }
                            .buttonStyle(.borderless)
                            .accessibilityLabel(Text("复制 Token"))
                        }
                    } header: {
                        Text("Token 令牌")
                    } footer: {
                        Text("节点已创建，在服务器上执行下方指令即可接入。")
                    }
                }

                Section {
                    Picker("平台", selection: $options.platform) {
                        ForEach(ClientInstallPlatform.allCases) { platform in
                            Text(verbatim: platform.title).tag(platform)
                        }
                    }
                    .pickerStyle(.segmented)
                }

                Section("安装选项") {
                    Toggle("禁用远程控制", isOn: $options.disableWebSsh)
                    Toggle("禁用自动更新", isOn: $options.disableAutoUpdate)
                    Toggle("忽略不安全证书", isOn: $options.ignoreUnsafeCert)
                    Toggle(isOn: $options.memoryIncludeCache) {
                        VStack(alignment: .leading, spacing: 2) {
                            Text("包含缓冲区内存")
                            Text("Agent 默认监测并上报已用内存，勾选此选项将上报已用内存+缓冲区内存。")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                    }
                    Toggle("从网卡获取 IP 地址", isOn: $options.getIpAddrFromNic)
                    Toggle("启用详细 GPU 监控", isOn: $options.enableGpu)
                    Toggle(isOn: $options.rustAgent) {
                        VStack(alignment: .leading, spacing: 2) {
                            Text("Rust 版 Agent")
                            Text("仅 Linux。功能与 Go 版一致，内存占用更小。")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                    }
                }

                Section("高级选项") {
                    optionField("指定安装版本", isOn: toggle(\.enableInstallVersion, clearing: \.installVersion), text: $options.installVersion, placeholder: "snapshot")
                    optionField("GitHub 代理", isOn: toggle(\.enableGhproxy, clearing: \.ghproxy), text: $options.ghproxy, placeholder: "https://ghfast.top/", keyboard: .URL)
                    optionField("安装目录", isOn: toggle(\.enableCustomDir, clearing: \.dir), text: $options.dir, placeholder: "安装目录，为空则使用默认目录(/opt/komari-agent)")
                    optionField("服务名称", isOn: toggle(\.enableCustomServiceName, clearing: \.serviceName), text: $options.serviceName, placeholder: "服务名称，为空则使用默认名称(komari-agent)")
                    optionField("只监测特定网卡", isOn: toggle(\.enableIncludeNics, clearing: \.includeNics), text: $options.includeNics, placeholder: "eth0,eth1")
                    optionField("排除特定网卡", isOn: toggle(\.enableExcludeNics, clearing: \.excludeNics), text: $options.excludeNics, placeholder: "lo")
                    optionField("只监测特定挂载点", isOn: toggle(\.enableIncludeMountpoints, clearing: \.includeMountpoints), text: $options.includeMountpoints, placeholder: "/;/home;/var")
                    optionField("采集间隔（秒）", isOn: toggle(\.enableInterval, clearing: \.interval, defaultValue: "1"), text: $options.interval, placeholder: "1", keyboard: .decimalPad)
                    optionField("网络统计月重置日", isOn: toggle(\.enableMonthRotate, clearing: \.monthRotate, defaultValue: "1"), text: $options.monthRotate, placeholder: "1", keyboard: .numberPad)
                    if options.enableMonthRotate {
                        Text("由被控端在本地按月重置计数器。更推荐在节点「流量管理」中由服务端统一控制周期，可免重启修改并支持校准。")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                }

                Section {
                    Text(verbatim: command)
                        .font(.system(.footnote, design: .monospaced))
                        .textSelection(.enabled)
                        .frame(maxWidth: .infinity, alignment: .leading)
                    Button {
                        UIPasteboard.general.string = command
                        copiedCommand = true
                    } label: {
                        if copiedCommand {
                            Label("已复制到剪贴板", systemImage: "checkmark")
                        } else {
                            Label("复制指令", systemImage: "doc.on.doc")
                        }
                    }
                    ShareLink(item: command) {
                        Label("分享指令", systemImage: "square.and.arrow.up")
                    }
                } header: {
                    Text("指令")
                } footer: {
                    if options.rustAgent && options.platform != .linux {
                        Text("Rust 版 Agent 只有 Linux 版本，其他平台会忽略该选项。")
                    }
                }
            }
            .navigationTitle("一键部署指令")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .principal) {
                    VStack(spacing: 0) {
                        Text("一键部署指令").font(.headline)
                        if !nodeName.isEmpty {
                            Text(verbatim: nodeName).font(.caption).foregroundStyle(.secondary)
                        }
                    }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("完成") { dismiss() }
                }
            }
            .onChange(of: command) { _, _ in copiedCommand = false }
            .task { await checkSnapshotBackend() }
        }
    }

    private var command: String {
        options.command(endpoint: client.baseURL.absoluteString, identityArgs: ["-t", token])
    }

    /// 勾选框关闭时清空对应输入；采集间隔与月重置日开启时默认填 1（与网页一致）
    private func toggle(_ flag: WritableKeyPath<ClientInstallOptions, Bool>, clearing value: WritableKeyPath<ClientInstallOptions, String>, defaultValue: String? = nil) -> Binding<Bool> {
        Binding(
            get: { options[keyPath: flag] },
            set: { enabled in
                var next = options
                next[keyPath: flag] = enabled
                if enabled {
                    if let defaultValue, next[keyPath: value].trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                        next[keyPath: value] = defaultValue
                    }
                } else {
                    next[keyPath: value] = ""
                }
                options = next
            }
        )
    }

    @ViewBuilder
    private func optionField(_ title: LocalizedStringKey, isOn: Binding<Bool>, text: Binding<String>, placeholder: LocalizedStringKey, keyboard: UIKeyboardType = .default) -> some View {
        Toggle(title, isOn: isOn.animation())
        if isOn.wrappedValue {
            TextField(placeholder, text: text)
                .keyboardType(keyboard)
                .textInputAutocapitalization(.never)
                .autocorrectionDisabled()
                .font(.system(.body, design: .monospaced))
        }
    }

    /// 主控是 snapshot 版本时自动勾选「指定安装版本」并填入 snapshot（useInstallOptions.ts）
    private func checkSnapshotBackend() async {
        guard !versionChecked else { return }
        versionChecked = true
        guard let info = try? await client.call("common:getVersion", nil, as: VersionInfo.self) else { return }
        let version = (info.version ?? "").trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        guard version.hasPrefix("snapshot") else { return }
        var next = options
        next.enableInstallVersion = true
        if next.installVersion.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            next.installVersion = "snapshot"
        }
        options = next
    }
}

private enum ClientInstallPlatform: String, CaseIterable, Identifiable {
    case linux, windows, macos, docker

    var id: String { rawValue }

    var title: String {
        switch self {
        case .linux: return "Linux"
        case .windows: return "Windows"
        case .macos: return "macOS"
        case .docker: return "Docker"
        }
    }
}

/// 对应网页的 InstallOptions 与各个 enableXxx 开关
private struct ClientInstallOptions {
    var platform: ClientInstallPlatform = .linux

    var disableWebSsh = false
    var disableAutoUpdate = false
    var ignoreUnsafeCert = false
    var memoryIncludeCache = false
    var getIpAddrFromNic = false
    var enableGpu = false
    var rustAgent = false

    var ghproxy = ""
    var dir = ""
    var serviceName = ""
    var includeNics = ""
    var excludeNics = ""
    var includeMountpoints = ""
    var interval = ""
    var monthRotate = ""
    var installVersion = ""

    var enableGhproxy = false
    var enableCustomDir = false
    var enableCustomServiceName = false
    var enableIncludeNics = false
    var enableExcludeNics = false
    var enableIncludeMountpoints = false
    var enableInterval = false
    var enableMonthRotate = false
    var enableInstallVersion = false

    /// buildInstallCommand：identityArgs 为 ["-t", token]
    func command(endpoint: String, identityArgs: [String]) -> String {
        let host = ClientInstallShell.stripTrailingSlashes(endpoint)
        // 控制器自身提供的 Agent 安装包入口（install.sh + 二进制 + 校验）
        let controllerBase = host + "/download/agent"
        var args: [String] = ["-e", host] + identityArgs
        if disableWebSsh { args.append("--disable-web-ssh") }
        if disableAutoUpdate { args.append("--disable-auto-update") }
        if ignoreUnsafeCert { args.append("--ignore-unsafe-cert") }
        if memoryIncludeCache { args.append("--memory-include-cache") }
        if getIpAddrFromNic { args.append("--get-ip-addr-from-nic") }
        if enableGpu { args.append("--gpu") }
        // Rust 精简版只有 Linux 二进制；其他平台忽略该选项
        if rustAgent && platform == .linux { args += ["--install-variant", "rust"] }

        let proxy = ClientInstallShell.trim(ghproxy)
        if enableGhproxy && !proxy.isEmpty {
            let finalURL = ClientInstallShell.stripTrailingSlashes(proxy.hasPrefix("http") ? proxy : "http://" + proxy)
            args += ["--install-ghproxy", finalURL]
        }
        let installDir = ClientInstallShell.trim(dir)
        if enableCustomDir && !installDir.isEmpty { args += ["--install-dir", installDir] }
        let service = ClientInstallShell.trim(serviceName)
        if enableCustomServiceName && !service.isEmpty { args += ["--install-service-name", service] }
        let version = ClientInstallShell.trim(installVersion)
        if enableInstallVersion && !version.isEmpty { args += ["--install-version", version] }
        let include = ClientInstallShell.trim(includeNics)
        if enableIncludeNics && !include.isEmpty { args += ["--include-nics", include] }
        let exclude = ClientInstallShell.trim(excludeNics)
        if enableExcludeNics && !exclude.isEmpty { args += ["--exclude-nics", exclude] }
        let mountpoints = ClientInstallShell.trim(includeMountpoints)
        if enableIncludeMountpoints && !mountpoints.isEmpty { args += ["--include-mountpoint", mountpoints] }
        if enableInterval {
            var value = "1"
            if let parsed = Double(ClientInstallShell.trim(interval)), parsed.isFinite, parsed >= 1 {
                value = ClientInstallShell.jsNumber(parsed)
            }
            args += ["-i", value]
        }
        if enableMonthRotate {
            let rotate = ClientInstallShell.trim(monthRotate)
            args += ["--month-rotate", rotate.isEmpty ? "1" : rotate]
        }

        let installSh = controllerBase + "/install.sh"
        switch platform {
        case .linux:
            // 从控制器下载 install.sh，并用 KOMARI_DL_BASE 让其直接取控制器的二进制与校验
            return "wget -qO- " + ClientInstallShell.quote(installSh) + " | "
                + "sudo KOMARI_DL_BASE=" + ClientInstallShell.quote(controllerBase) + " bash -s -- "
                + ClientInstallShell.quote(args)
        case .windows:
            let installPs1 = controllerBase + "/install.ps1"
            // 不使用 $env:，整条指令粘贴到 cmd 或 PowerShell 都不会被外层提前展开
            var command = "powershell.exe -NoProfile -ExecutionPolicy Bypass -Command "
                + "\"[Environment]::SetEnvironmentVariable('KOMARI_DL_BASE'," + ClientInstallShell.powerShell(controllerBase) + ");"
                + " iwr " + ClientInstallShell.powerShell(installPs1)
                + " -UseBasicParsing -OutFile 'install.ps1'; &"
                + " '.\\install.ps1'"
            for arg in args {
                command += " " + ClientInstallShell.powerShell(arg)
            }
            command += "\""
            return command
        case .macos:
            return "KOMARI_DL_BASE=" + ClientInstallShell.quote(controllerBase) + " "
                + "zsh <(curl -sL " + ClientInstallShell.quote(installSh) + ") "
                + ClientInstallShell.quote(args)
        case .docker:
            // Docker 运行时不支持安装脚本专用参数，剔除它们及其取值
            let installOnlyFlags: Set<String> = ["--install-ghproxy", "--install-dir", "--install-service-name", "--install-version"]
            var dockerArgs: [String] = []
            var index = 0
            while index < args.count {
                if installOnlyFlags.contains(args[index]) {
                    index += 2
                    continue
                }
                dockerArgs.append(args[index])
                index += 1
            }
            return "docker run -d --name komari-agent --restart=always "
                + "ghcr.io/" + ClientInstallShell.agentRepository + ":latest "
                + ClientInstallShell.quote(dockerArgs)
        }
    }
}

/// utils/shellQuote.ts 与 ownedSources.ts 的移植
private enum ClientInstallShell {
    static let agentRepository = "wugan666/komari-agent"

    private static let unsafeCharacters = CharacterSet.whitespacesAndNewlines
        .union(CharacterSet(charactersIn: "\"'\\$`!#&*();<>?[]^{|}~"))

    static func trim(_ value: String) -> String {
        value.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    static func stripTrailingSlashes(_ value: String) -> String {
        var text = value
        while text.hasSuffix("/") { text.removeLast() }
        return text
    }

    /// quoteShellArg
    static func quote(_ value: String) -> String {
        let trimmed = trim(value)
        if trimmed.isEmpty { return "''" }
        if trimmed.rangeOfCharacter(from: unsafeCharacters) == nil { return trimmed }
        return "'" + trimmed.replacingOccurrences(of: "'", with: "'\\''") + "'"
    }

    /// quoteShellArgs
    static func quote(_ args: [String]) -> String {
        args.map { quote($0) }.joined(separator: " ")
    }

    /// quotePowerShellArg
    static func powerShell(_ value: String) -> String {
        "'" + trim(value).replacingOccurrences(of: "'", with: "''") + "'"
    }

    /// 与 JS 的 String(number) 一致：整数不带小数点
    static func jsNumber(_ value: Double) -> String {
        if value == value.rounded(), abs(value) < 1e15 { return String(Int64(value)) }
        return String(value)
    }
}
