import SwiftUI
import UserNotifications

struct SettingsView: View {
    @Environment(AppModel.self) private var model
    @AppStorage("appearance") private var appearance = Appearance.system.rawValue
    @State private var notificationStatus: UNAuthorizationStatus = .notDetermined
    @State private var pushMessage: String?
    @State private var sendingTest = false

    private var version: String {
        let info = Bundle.main.infoDictionary
        let short = info?["CFBundleShortVersionString"] as? String ?? "?"
        let build = info?["CFBundleVersion"] as? String ?? "?"
        return "\(short) (\(build))"
    }

    var body: some View {
        NavigationStack {
            Form {
                Section("面板") {
                    NavigationLink {
                        InstancesView()
                    } label: {
                        LabeledContent("管理面板", value: model.selected?.displayName ?? "")
                    }
                }
                Section("外观") {
                    Picker("主题", selection: $appearance) {
                        ForEach(Appearance.allCases) { Text($0.title).tag($0.rawValue) }
                    }
                    Button("语言") {
                        if let url = URL(string: UIApplication.openSettingsURLString) { UIApplication.shared.open(url) }
                    }
                }
                Section {
                    LabeledContent("通知权限", value: statusText)
                    if notificationStatus == .notDetermined || notificationStatus == .denied {
                        Button("开启通知") {
                            Task {
                                if notificationStatus == .denied, let url = URL(string: UIApplication.openSettingsURLString) {
                                    await UIApplication.shared.open(url)
                                } else {
                                    await PushManager.shared.requestAuthorization()
                                }
                                notificationStatus = await PushManager.shared.authorizationStatus()
                            }
                        }
                    }
                    LabeledContent("设备登记", value: PushManager.shared.deviceToken == nil ? String(localized: "未登记") : String(localized: "已登记"))
                    if model.selected?.isAdmin == true {
                        Button {
                            Task { await sendTest() }
                        } label: {
                            HStack {
                                Text("发送测试推送")
                                if sendingTest { Spacer(); ProgressView() }
                            }
                        }
                        .disabled(sendingTest)
                    }
                    if let pushMessage { Text(verbatim: pushMessage).font(.footnote).foregroundStyle(.secondary) }
                } header: {
                    Text("推送通知")
                } footer: {
                    Text("离线、到期、流量等告警由面板通过 APNs 推送。需在面板「通知 → iOS 推送」中填写 APNs 密钥；未签名安装包无法接收推送。")
                }
                Section("关于") {
                    LabeledContent("版本", value: version)
                    Link(destination: SharedConfig.repositoryURL) {
                        Label("源代码", systemImage: "chevron.left.forwardslash.chevron.right")
                    }
                    Link(destination: URL(string: "https://github.com/komari-monitor/komari")!) {
                        Label("Komari 项目", systemImage: "server.rack")
                    }
                    Link(destination: URL(string: "https://github.com/icylian/Yanami")!) {
                        Label("界面参考：Yanami（Android）", systemImage: "heart")
                    }
                }
            }
            .navigationTitle("设置")
            .task { notificationStatus = await PushManager.shared.authorizationStatus() }
        }
    }

    private var statusText: String {
        switch notificationStatus {
        case .authorized, .provisional, .ephemeral: return String(localized: "已开启")
        case .denied: return String(localized: "已拒绝")
        default: return String(localized: "未设置")
        }
    }

    private func sendTest() async {
        guard let client = model.client else { return }
        sendingTest = true
        defer { sendingTest = false }
        await PushManager.shared.registerWithInstances()
        do {
            let result = try await client.callJSON("admin:testPush", PushManager.shared.deviceToken.map { ["token": $0] } ?? [:])
            let results = result.array ?? []
            let delivered = results.filter { $0["status"]?.int == 200 }.count
            let reasons = results.compactMap { $0["reason"]?.string }.filter { !$0.isEmpty }
            pushMessage = String(localized: "已送达：\(String(delivered))/\(String(results.count))")
                + (reasons.isEmpty ? "" : " · " + Set(reasons).sorted().joined(separator: ", "))
        } catch {
            pushMessage = error.localizedDescription
        }
    }
}
