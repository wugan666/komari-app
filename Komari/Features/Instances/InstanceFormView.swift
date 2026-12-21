import SwiftUI

/// 添加 / 编辑实例，或在会话失效后重新登录。
struct InstanceFormView: View {
    enum Mode {
        case create
        case edit(Instance)
        case relogin(Instance)
    }

    let mode: Mode
    var isOnboarding = false

    @Environment(AppModel.self) private var model
    @Environment(\.dismiss) private var dismiss

    @State private var name = ""
    @State private var url = ""
    @State private var authMode = AuthMode.password
    @State private var username = ""
    @State private var password = ""
    @State private var otp = ""
    @State private var apiKey = ""
    @State private var rememberPassword = true
    @State private var needsOTP = false
    @State private var isWorking = false
    @State private var error: String?
    @State private var loaded = false

    private var existing: Instance? {
        switch mode {
        case .create: return nil
        case let .edit(instance), let .relogin(instance): return instance
        }
    }

    private var isRelogin: Bool { if case .relogin = mode { return true } else { return false } }

    var body: some View {
        Form {
            if isOnboarding {
                Section {
                    VStack(alignment: .leading, spacing: 6) {
                        Text("欢迎使用 Komari").font(.title2.weight(.bold))
                        Text("连接你的 Komari 面板，随时查看服务器状态。").foregroundStyle(.secondary)
                    }
                    .padding(.vertical, 6)
                }
            }
            if !isRelogin {
                Section("面板") {
                    TextField("名称（可选）", text: $name)
                    TextField("https://komari.example.com", text: $url)
                        .keyboardType(.URL)
                        .textContentType(.URL)
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled()
                }
                Section {
                    Picker("登录方式", selection: $authMode) {
                        ForEach(AuthMode.allCases) { Text($0.title).tag($0) }
                    }
                    .pickerStyle(.segmented)
                } footer: {
                    Text(footer)
                }
            }
            switch authMode {
            case .password:
                Section(isRelogin ? LocalizedStringKey("重新登录") : LocalizedStringKey("账号")) {
                    TextField("用户名", text: $username)
                        .textContentType(.username)
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled()
                    SecureField("密码", text: $password)
                        .textContentType(.password)
                    if needsOTP {
                        TextField("两步验证码", text: $otp)
                            .keyboardType(.numberPad)
                            .textContentType(.oneTimeCode)
                    }
                    Toggle("记住密码（会话过期时自动登录）", isOn: $rememberPassword)
                }
            case .apiKey:
                Section("API Key") {
                    SecureField("API Key", text: $apiKey)
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled()
                }
            case .guest:
                EmptyView()
            }
            if let error {
                Section { ErrorBanner(message: error) }
            }
            Section {
                Button {
                    Task { await submit() }
                } label: {
                    HStack {
                        Spacer()
                        if isWorking { ProgressView() } else { Text(isRelogin ? "登录" : "保存").bold() }
                        Spacer()
                    }
                }
                .disabled(isWorking || !canSubmit)
            }
        }
        .navigationTitle(title)
        .navigationBarTitleDisplayMode(isOnboarding ? .large : .inline)
        .toolbar {
            if !isOnboarding {
                ToolbarItem(placement: .cancellationAction) {
                    Button("取消") { dismiss() }
                }
            }
        }
        .onAppear(perform: prefill)
        .interactiveDismissDisabled(isWorking)
    }

    private var title: LocalizedStringKey {
        switch mode {
        case .create: return isOnboarding ? "Komari" : "添加面板"
        case .edit: return "编辑面板"
        case .relogin: return "登录已失效"
        }
    }

    private var footer: LocalizedStringKey {
        switch authMode {
        case .password: return "使用面板管理员账号登录，可使用终端、文件管理、批量命令和推送。"
        case .apiKey: return "在面板「账户 → API Key」中创建。可用功能取决于 Key 的权限范围。"
        case .guest: return "只能查看面板公开的节点信息。"
        }
    }

    private var canSubmit: Bool {
        if !isRelogin && KomariClient.normalizeBaseURL(url) == nil { return false }
        switch authMode {
        case .password: return !username.isEmpty && (!password.isEmpty || existing != nil)
        case .apiKey: return !apiKey.isEmpty || existing != nil
        case .guest: return true
        }
    }

    private func prefill() {
        guard !loaded else { return }
        loaded = true
        guard let existing else { return }
        name = existing.name
        url = existing.baseURL
        authMode = existing.authMode
        username = existing.username
        rememberPassword = InstanceStore.password(for: existing.id) != nil || !isRelogin
    }

    private func submit() async {
        guard let baseURL = KomariClient.normalizeBaseURL(isRelogin ? (existing?.baseURL ?? url) : url) else {
            error = KomariError.invalidURL.localizedDescription
            return
        }
        isWorking = true
        error = nil
        defer { isWorking = false }

        var instance = existing ?? Instance(name: "", baseURL: "", authMode: authMode)
        if !isRelogin {
            instance.name = name.trimmingCharacters(in: .whitespaces)
            instance.baseURL = baseURL.absoluteString
            instance.authMode = authMode
        }
        instance.username = authMode == .password ? username : ""

        do {
            var credential: String?
            var savedPassword: String?
            switch authMode {
            case .password:
                let secret = password.isEmpty ? (existing.flatMap { InstanceStore.password(for: $0.id) } ?? "") : password
                if secret.isEmpty, let existing, existing.authMode == .password, existing.username == username,
                   let token = InstanceStore.credential(for: existing.id) {
                    credential = token
                } else {
                    credential = try await KomariClient.login(baseURL: baseURL, username: username, password: secret, otp: otp)
                }
                savedPassword = rememberPassword && !secret.isEmpty ? secret : nil
            case .apiKey:
                credential = apiKey.isEmpty ? existing.flatMap { InstanceStore.credential(for: $0.id) } : apiKey
            case .guest:
                credential = nil
            }

            let client = KomariClient(instance: instance, credential: credential)
            _ = try await client.nodes()
            if instance.name.isEmpty {
                instance.name = (try? await client.callJSON("common:getPublicInfo"))?["sitename"]?.string ?? instance.displayHost
            }
            model.reloginInstance = nil
            model.save(instance, credential: credential, password: savedPassword)
            if instance.isAdmin {
                Task { await PushManager.shared.requestAuthorization() }
            }
            if !isOnboarding { dismiss() }
        } catch KomariError.twoFactorRequired {
            needsOTP = true
            error = KomariError.twoFactorRequired.localizedDescription
        } catch {
            self.error = error.localizedDescription
        }
    }
}
