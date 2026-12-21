import SwiftUI
import UIKit
import UniformTypeIdentifiers

/// 远程文件管理：面包屑导航、目录浏览、搜索、上传下载、重命名 / 移动 / 复制 / 删除、权限与所有者、小文本文件在线编辑。
/// 接口与官方 Web 面板一致：admin:file* JSON-RPC + /api/admin/client/:uuid/file/upload|download。
struct FileBrowserView: View {
    let client: KomariClient
    let node: Node

    @State private var model: FilesBrowserModel
    @State private var prompt: FilesPrompt?
    @State private var promptText = ""
    @State private var promptText2 = ""
    @State private var pendingDelete: FilesEntry?
    @State private var largeFile: FilesEntry?
    @State private var editing: FilesEntry?
    @State private var showImporter = false

    init(client: KomariClient, node: Node) {
        self.client = client
        self.node = node
        _model = State(initialValue: FilesBrowserModel(client: client, uuid: node.uuid))
    }

    var body: some View {
        List {
            if let error = model.loadError {
                Section {
                    ErrorBanner(message: error)
                }
            }
            if model.isSearching || model.searchResults != nil {
                searchSection
            } else {
                entriesSection
            }
        }
        .listStyle(.plain)
        .overlay {
            if model.isLoading && model.entries.isEmpty && model.loadError == nil && model.searchResults == nil {
                ProgressView()
            }
        }
        .safeAreaInset(edge: .top, spacing: 0) {
            if !model.path.isEmpty {
                FilesBreadcrumbBar(path: model.path) { model.navigate(to: $0) }
            }
        }
        .safeAreaInset(edge: .bottom, spacing: 0) {
            if let transfer = model.transfer {
                FilesTransferBar(transfer: transfer) { model.cancelTransfer() }
            }
        }
        .searchable(text: $model.searchText, prompt: Text("搜索当前目录及子目录"))
        .searchScopes($model.searchContent) {
            Text("文件名").tag(false)
            Text("文件内容").tag(true)
        }
        .onSubmit(of: .search) { model.runSearch() }
        .onChange(of: model.searchText) { _, text in
            if text.isEmpty { model.clearSearch() }
        }
        .onChange(of: model.searchContent) { _, _ in
            if model.searchResults != nil || model.isSearching { model.runSearch() }
        }
        .refreshable { await model.reload() }
        .navigationTitle(Text(verbatim: node.displayName))
        .navigationBarTitleDisplayMode(.inline)
        .toolbar { toolbarContent }
        .task { await model.start() }
        .fileImporter(isPresented: $showImporter, allowedContentTypes: [.item], allowsMultipleSelection: true) { result in
            switch result {
            case let .success(urls): model.upload(urls)
            case let .failure(error): model.operationError = error.localizedDescription
            }
        }
        .sheet(item: $editing) { entry in
            FilesEditorView(client: client, uuid: node.uuid, path: entry.path, name: entry.displayName, knownSize: entry.size)
        }
        .sheet(item: $model.shareItem) { item in
            FilesShareSheet(url: item.url)
                .presentationDetents([.medium, .large])
                .ignoresSafeArea()
        }
        .alert(Text(prompt?.kind.title ?? ""), isPresented: promptPresented, presenting: prompt) { current in
            TextField(current.kind.placeholder, text: $promptText)
                .textInputAutocapitalization(.never)
                .autocorrectionDisabled()
            if current.kind.isChown {
                TextField("用户组", text: $promptText2)
                    .textInputAutocapitalization(.never)
                    .autocorrectionDisabled()
            }
            Button("取消", role: .cancel) {}
            Button("确定") { submit(current) }
        } message: { current in
            Text(current.kind.message)
        }
        .confirmationDialog(Text("确认删除"), isPresented: deletePresented, titleVisibility: .visible, presenting: pendingDelete) { entry in
            Button("删除", role: .destructive) {
                Task { await model.delete(entry) }
            }
            Button("取消", role: .cancel) {}
        } message: { entry in
            if entry.isDirectory {
                Text("将删除文件夹“\(entry.displayName)”及其中的全部内容，无法恢复。")
            } else {
                Text("将删除“\(entry.displayName)”，无法恢复。")
            }
        }
        .confirmationDialog(Text("文件过大"), isPresented: largeFilePresented, titleVisibility: .visible, presenting: largeFile) { entry in
            Button("下载") { model.download(entry) }
            Button("取消", role: .cancel) {}
        } message: { entry in
            Text("“\(entry.displayName)”超过 1 MB，无法在线编辑，可以下载后查看。")
        }
        .alert("操作失败", isPresented: errorPresented) {
            Button("好", role: .cancel) {}
        } message: {
            Text(verbatim: model.operationError ?? "")
        }
    }

    // MARK: 列表

    @ViewBuilder
    private var entriesSection: some View {
        Section {
            if model.entries.isEmpty && !model.isLoading && model.loadError == nil && !model.path.isEmpty {
                Text("此目录为空")
                    .foregroundStyle(.secondary)
            }
            ForEach(model.entries) { entry in
                entryRow(entry)
            }
        } footer: {
            if !model.entries.isEmpty {
                let folders = model.entries.filter(\.isDirectory).count
                Text("\(folders) 个文件夹，\(model.entries.count - folders) 个文件")
            }
        }
    }

    private func entryRow(_ entry: FilesEntry) -> some View {
        Button {
            open(entry)
        } label: {
            FilesEntryRow(entry: entry)
        }
        .contextMenu { entryMenu(entry) }
        .swipeActions(edge: .trailing, allowsFullSwipe: false) {
            Button {
                pendingDelete = entry
            } label: {
                Label("删除", systemImage: "trash")
            }
            .tint(.red)
            Button {
                showPrompt(.rename(entry))
            } label: {
                Label("重命名", systemImage: "pencil")
            }
            .tint(.orange)
        }
        .swipeActions(edge: .leading, allowsFullSwipe: true) {
            if !entry.isDirectory {
                Button {
                    model.download(entry)
                } label: {
                    Label("下载", systemImage: "arrow.down.circle")
                }
                .tint(.blue)
            }
        }
    }

    @ViewBuilder
    private func entryMenu(_ entry: FilesEntry) -> some View {
        if entry.isDirectory {
            Button { model.navigate(to: entry.path) } label: { Label("打开", systemImage: "folder") }
        } else {
            Button { open(entry) } label: { Label("查看 / 编辑", systemImage: "doc.text") }
            Button { model.download(entry) } label: { Label("下载", systemImage: "arrow.down.circle") }
        }
        Button { showPrompt(.rename(entry)) } label: { Label("重命名", systemImage: "pencil") }
        Button { showPrompt(.move(entry)) } label: { Label("移动到…", systemImage: "folder.badge.gearshape") }
        Button { showPrompt(.copy(entry)) } label: { Label("复制到…", systemImage: "plus.square.on.square") }
        Button { showPrompt(.chmod(entry)) } label: { Label("修改权限", systemImage: "lock") }
        if entry.supportsOwnership {
            Button { showPrompt(.chown(entry)) } label: { Label("修改所有者", systemImage: "person") }
        }
        Button { UIPasteboard.general.string = entry.path } label: { Label("复制路径", systemImage: "doc.on.doc") }
        Divider()
        Button(role: .destructive) { pendingDelete = entry } label: { Label("删除", systemImage: "trash") }
    }

    @ViewBuilder
    private var searchSection: some View {
        Section {
            if let results = model.searchResults {
                if results.isEmpty {
                    Text("没有找到匹配项")
                        .foregroundStyle(.secondary)
                }
                ForEach(results) { match in
                    Button {
                        openMatch(match)
                    } label: {
                        FilesSearchRow(match: match, root: model.path)
                    }
                    .contextMenu {
                        Button { model.navigate(to: FilesPath.dirname(match.path)) } label: { Label("打开所在目录", systemImage: "folder") }
                        Button { UIPasteboard.general.string = match.path } label: { Label("复制路径", systemImage: "doc.on.doc") }
                    }
                }
            } else {
                HStack(spacing: 10) {
                    ProgressView()
                    Text("正在搜索…")
                        .foregroundStyle(.secondary)
                }
            }
        } header: {
            if let results = model.searchResults {
                if model.searchLimited {
                    Text("结果过多，仅显示前 \(results.count) 项")
                } else {
                    Text("找到 \(results.count) 项")
                }
            }
        }
    }

    // MARK: 工具栏

    @ToolbarContentBuilder
    private var toolbarContent: some ToolbarContent {
        ToolbarItemGroup(placement: .topBarTrailing) {
            if model.isBusy || model.isSearching {
                ProgressView()
            }
            Button {
                model.goUp()
            } label: {
                Label("上级目录", systemImage: "arrow.up")
            }
            .disabled(model.path.isEmpty || model.path == "/")
            Menu {
                Button { showPrompt(.newFolder) } label: { Label("新建文件夹", systemImage: "folder.badge.plus") }
                Button { showPrompt(.newFile) } label: { Label("新建文件", systemImage: "doc.badge.plus") }
                Button { showImporter = true } label: { Label("上传文件", systemImage: "square.and.arrow.up") }
                    .disabled(model.transfer != nil)
                Divider()
                Button { showPrompt(.goTo) } label: { Label("前往路径", systemImage: "arrow.right.circle") }
                Button { UIPasteboard.general.string = model.path } label: { Label("复制当前路径", systemImage: "doc.on.doc") }
            } label: {
                Label("更多", systemImage: "plus.circle")
            }
            .disabled(model.path.isEmpty)
        }
    }

    // MARK: 动作

    private func open(_ entry: FilesEntry) {
        if entry.isDirectory {
            model.navigate(to: entry.path)
        } else if entry.byteSize > FilesAPI.maxEditableBytes {
            largeFile = entry
        } else {
            editing = entry
        }
    }

    private func openMatch(_ match: FilesSearchMatch) {
        if match.isDirectory {
            model.navigate(to: match.path)
        } else {
            editing = FilesEntry(name: FilesPath.basename(match.path), path: match.path)
        }
    }

    private func showPrompt(_ kind: FilesPromptKind) {
        promptText = ""
        promptText2 = ""
        switch kind {
        case .newFolder, .newFile:
            break
        case .goTo:
            promptText = model.path
        case let .rename(entry):
            promptText = entry.displayName
        case .move, .copy:
            promptText = model.path
        case let .chmod(entry):
            promptText = entry.mode_octal ?? ""
        case let .chown(entry):
            promptText = entry.owner ?? ""
            promptText2 = entry.group ?? ""
        }
        prompt = FilesPrompt(kind: kind)
    }

    private func submit(_ current: FilesPrompt) {
        let text = promptText
        let text2 = promptText2
        Task {
            switch current.kind {
            case .newFolder: await model.createFolder(named: text)
            case .newFile: await model.createFile(named: text)
            case .goTo: await model.goTo(text)
            case let .rename(entry): await model.rename(entry, to: text)
            case let .move(entry): await model.move(entry, toDirectory: text)
            case let .copy(entry): await model.copy(entry, toDirectory: text)
            case let .chmod(entry): await model.chmod(entry, mode: text)
            case let .chown(entry): await model.chown(entry, owner: text, group: text2)
            }
        }
    }

    private var promptPresented: Binding<Bool> {
        Binding(get: { prompt != nil }, set: { if !$0 { prompt = nil } })
    }

    private var deletePresented: Binding<Bool> {
        Binding(get: { pendingDelete != nil }, set: { if !$0 { pendingDelete = nil } })
    }

    private var largeFilePresented: Binding<Bool> {
        Binding(get: { largeFile != nil }, set: { if !$0 { largeFile = nil } })
    }

    private var errorPresented: Binding<Bool> {
        Binding(get: { model.operationError != nil }, set: { if !$0 { model.operationError = nil } })
    }
}

// MARK: - 输入框

fileprivate enum FilesPromptKind {
    case newFolder
    case newFile
    case goTo
    case rename(FilesEntry)
    case move(FilesEntry)
    case copy(FilesEntry)
    case chmod(FilesEntry)
    case chown(FilesEntry)

    var title: LocalizedStringKey {
        switch self {
        case .newFolder: return "新建文件夹"
        case .newFile: return "新建文件"
        case .goTo: return "前往路径"
        case .rename: return "重命名"
        case .move: return "移动到"
        case .copy: return "复制到"
        case .chmod: return "修改权限"
        case .chown: return "修改所有者"
        }
    }

    var placeholder: LocalizedStringKey {
        switch self {
        case .newFolder: return "文件夹名称"
        case .newFile: return "文件名"
        case .goTo: return "路径，支持 ~"
        case .rename: return "新名称"
        case .move, .copy: return "目标目录"
        case .chmod: return "八进制权限，如 0644"
        case .chown: return "用户"
        }
    }

    var message: LocalizedStringKey {
        switch self {
        case .newFolder: return "在当前目录中创建文件夹"
        case .newFile: return "在当前目录中创建空文件"
        case .goTo: return "输入要打开的目录或文件路径"
        case let .rename(entry): return "重命名“\(entry.displayName)”"
        case let .move(entry): return "将“\(entry.displayName)”移动到输入的目录中"
        case let .copy(entry): return "将“\(entry.displayName)”复制到输入的目录中"
        case let .chmod(entry): return "当前权限：\(entry.mode_octal ?? "-") \(entry.mode ?? "")"
        case let .chown(entry): return "修改“\(entry.displayName)”的用户与用户组，可填名称或数字 ID"
        }
    }

    var isChown: Bool {
        if case .chown = self { return true }
        return false
    }
}

fileprivate struct FilesPrompt: Identifiable {
    let id = UUID()
    let kind: FilesPromptKind
}

// MARK: - 行视图

private enum FilesIconStyle {
    static func style(name: String, isDirectory: Bool, isSymlink: Bool) -> (symbol: String, color: Color) {
        if isDirectory { return ("folder.fill", .blue) }
        switch (name as NSString).pathExtension.lowercased() {
        case "txt", "md", "log", "csv", "rst":
            return ("doc.text", .secondary)
        case "conf", "cfg", "ini", "toml", "yaml", "yml", "json", "xml", "env", "service", "properties":
            return ("gearshape", .gray)
        case "sh", "bash", "zsh", "fish", "py", "js", "ts", "go", "rs", "c", "h", "cpp", "hpp", "java", "rb", "php", "swift", "lua", "pl", "kt":
            return ("chevron.left.forwardslash.chevron.right", .purple)
        case "png", "jpg", "jpeg", "gif", "webp", "bmp", "svg", "heic", "ico", "avif", "tif", "tiff":
            return ("photo", .pink)
        case "mp4", "mkv", "mov", "avi", "webm", "flv", "m4v":
            return ("film", .indigo)
        case "mp3", "wav", "flac", "ogg", "m4a", "aac":
            return ("music.note", .orange)
        case "zip", "tar", "gz", "tgz", "xz", "bz2", "7z", "rar", "zst", "deb", "rpm":
            return ("doc.zipper", .brown)
        case "pdf":
            return ("doc.richtext", .red)
        case "pem", "key", "crt", "cer", "pub":
            return ("key", .yellow)
        case "db", "sqlite", "sql":
            return ("cylinder", .teal)
        default:
            return (isSymlink ? "link" : "doc", .secondary)
        }
    }
}

private struct FilesEntryRow: View {
    let entry: FilesEntry

    var body: some View {
        let style = FilesIconStyle.style(name: entry.displayName, isDirectory: entry.isDirectory, isSymlink: entry.isSymlink)
        HStack(spacing: 12) {
            Image(systemName: style.symbol)
                .font(.title3)
                .foregroundStyle(style.color)
                .frame(width: 30)
                .overlay(alignment: .bottomTrailing) {
                    if entry.isSymlink {
                        Image(systemName: "arrow.turn.up.right")
                            .font(.system(size: 9, weight: .bold))
                            .foregroundStyle(.secondary)
                            .offset(x: 2, y: 2)
                    }
                }
            VStack(alignment: .leading, spacing: 3) {
                Text(verbatim: entry.displayName)
                    .foregroundStyle(.primary)
                    .lineLimit(1)
                    .truncationMode(.middle)
                HStack(spacing: 8) {
                    if !entry.isDirectory {
                        Text(verbatim: Format.bytes(entry.byteSize))
                    }
                    if let date = entry.modifiedAt {
                        Text(verbatim: date.formatted(date: .numeric, time: .shortened))
                    }
                }
                .font(.caption)
                .foregroundStyle(.secondary)
                HStack(spacing: 8) {
                    if let mode = entry.mode, !mode.isEmpty {
                        Text(verbatim: mode)
                    }
                    if let ownership = entry.ownership {
                        Text(verbatim: ownership)
                            .lineLimit(1)
                    }
                    if entry.isSymlink, let target = entry.target, !target.isEmpty {
                        Text(verbatim: "→ " + target)
                            .lineLimit(1)
                            .truncationMode(.middle)
                    }
                }
                .font(.caption2.monospaced())
                .foregroundStyle(.secondary)
            }
            Spacer(minLength: 0)
            if entry.isDirectory {
                Image(systemName: "chevron.right")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(.tertiary)
            }
        }
        .contentShape(Rectangle())
    }
}

private struct FilesSearchRow: View {
    let match: FilesSearchMatch
    let root: String

    var body: some View {
        let name = FilesPath.basename(match.path)
        let style = FilesIconStyle.style(name: name, isDirectory: match.isDirectory, isSymlink: false)
        HStack(spacing: 12) {
            Image(systemName: style.symbol)
                .font(.title3)
                .foregroundStyle(style.color)
                .frame(width: 30)
            VStack(alignment: .leading, spacing: 3) {
                Text(verbatim: name)
                    .foregroundStyle(.primary)
                    .lineLimit(1)
                    .truncationMode(.middle)
                Text(verbatim: FilesPath.relative(match.path, to: root))
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
                    .truncationMode(.middle)
                if let line = match.line, line > 0, let text = match.text, !text.isEmpty {
                    Text(verbatim: "\(line): " + text.trimmingCharacters(in: .whitespaces))
                        .font(.caption.monospaced())
                        .foregroundStyle(.secondary)
                        .lineLimit(2)
                }
            }
            Spacer(minLength: 0)
        }
        .contentShape(Rectangle())
    }
}

private struct FilesBreadcrumbBar: View {
    let path: String
    let onSelect: (String) -> Void

    var body: some View {
        let crumbs = FilesPath.crumbs(path)
        let current = FilesPath.normalize(path)
        ScrollViewReader { proxy in
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 2) {
                    ForEach(crumbs) { crumb in
                        if crumb.path != "/" {
                            Image(systemName: "chevron.right")
                                .font(.caption2)
                                .foregroundStyle(.tertiary)
                        }
                        Button {
                            onSelect(crumb.path)
                        } label: {
                            Group {
                                if crumb.path == "/" {
                                    Image(systemName: "externaldrive")
                                } else {
                                    Text(verbatim: crumb.name)
                                }
                            }
                            .font(.subheadline)
                            .lineLimit(1)
                            .padding(.horizontal, 8)
                            .padding(.vertical, 4)
                            .background(crumb.path == current ? Color.accentColor.opacity(0.15) : Color.clear, in: Capsule())
                            .foregroundStyle(crumb.path == current ? Color.accentColor : Color.primary)
                        }
                        .buttonStyle(.plain)
                        .id(crumb.path)
                    }
                }
                .padding(.horizontal, 12)
                .padding(.vertical, 6)
            }
            .onAppear { proxy.scrollTo(current, anchor: .trailing) }
            .onChange(of: current) { _, newValue in
                withAnimation { proxy.scrollTo(newValue, anchor: .trailing) }
            }
        }
        .background(.bar)
        .overlay(alignment: .bottom) { Divider() }
    }
}

private struct FilesTransferBar: View {
    let transfer: FilesTransfer
    let onCancel: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack(spacing: 8) {
                Image(systemName: transfer.kind == .upload ? "arrow.up.circle.fill" : "arrow.down.circle.fill")
                    .foregroundStyle(Color.accentColor)
                Text(verbatim: transfer.name)
                    .font(.subheadline.weight(.medium))
                    .lineLimit(1)
                    .truncationMode(.middle)
                if transfer.fraction == nil {
                    ProgressView()
                        .controlSize(.small)
                }
                Spacer()
                Button("取消", role: .cancel, action: onCancel)
                    .font(.subheadline)
            }
            if let fraction = transfer.fraction {
                ProgressView(value: min(max(fraction, 0), 1))
            }
            Text(verbatim: detail)
                .font(.caption)
                .foregroundStyle(.secondary)
                .monospacedDigit()
        }
        .padding(.horizontal)
        .padding(.vertical, 10)
        .background(.bar)
        .overlay(alignment: .top) { Divider() }
    }

    private var detail: String {
        switch transfer.kind {
        case .upload:
            let prefix = transfer.count > 1 ? "\(transfer.index)/\(transfer.count) · " : ""
            return prefix + String(localized: "上传中") + " · \(Format.bytes(transfer.sent)) / \(Format.bytes(transfer.total)) · \(Format.ratio(transfer.fraction ?? 0))"
        case .download:
            let size = transfer.total > 0 ? " · " + Format.bytes(transfer.total) : ""
            return String(localized: "下载中") + size
        }
    }
}

/// 下载完成后弹出系统分享面板（可存储到“文件”、AirDrop 等）
private struct FilesShareSheet: UIViewControllerRepresentable {
    let url: URL

    func makeUIViewController(context: Context) -> UIActivityViewController {
        UIActivityViewController(activityItems: [url], applicationActivities: nil)
    }

    func updateUIViewController(_ uiViewController: UIActivityViewController, context: Context) {}
}
