import SwiftUI
import UIKit

/// 小文本文件（≤ 1 MB、UTF-8、不含 NUL）的查看与编辑：admin:fileRead 读取，admin:fileWrite 保存。
struct FilesEditorView: View {
    private let name: String
    @State private var model: FilesEditorModel
    @State private var confirmDiscard = false
    @Environment(\.dismiss) private var dismiss

    init(client: KomariClient, uuid: String, path: String, name: String, knownSize: Int64?) {
        self.name = name
        _model = State(initialValue: FilesEditorModel(client: client, uuid: uuid, path: path, knownSize: knownSize))
    }

    var body: some View {
        NavigationStack {
            content
                .navigationTitle(Text(verbatim: name))
                .navigationBarTitleDisplayMode(.inline)
                .toolbar {
                    ToolbarItem(placement: .cancellationAction) {
                        Button("关闭") {
                            if model.isDirty {
                                confirmDiscard = true
                            } else {
                                dismiss()
                            }
                        }
                    }
                    ToolbarItem(placement: .confirmationAction) {
                        if model.isSaving {
                            ProgressView()
                        } else {
                            Button("保存") {
                                Task { await model.save() }
                            }
                            .disabled(!model.canSave)
                        }
                    }
                }
        }
        .interactiveDismissDisabled(model.isDirty)
        .task { await model.load() }
        .confirmationDialog(Text("放弃未保存的修改？"), isPresented: $confirmDiscard, titleVisibility: .visible) {
            Button("放弃修改", role: .destructive) { dismiss() }
            Button("继续编辑", role: .cancel) {}
        }
        .alert("保存失败", isPresented: saveErrorPresented) {
            Button("好", role: .cancel) {}
        } message: {
            Text(verbatim: model.saveError ?? "")
        }
    }

    @ViewBuilder
    private var content: some View {
        switch model.phase {
        case .loading:
            ProgressView("正在读取…")
                .frame(maxWidth: .infinity, maxHeight: .infinity)
        case let .failed(message):
            ContentUnavailableView {
                Label("无法打开", systemImage: "doc.questionmark")
            } description: {
                Text(verbatim: message)
            }
        case .loaded:
            FilesCodeTextView(text: $model.text)
                .safeAreaInset(edge: .bottom, spacing: 0) { statusBar }
        }
    }

    private var statusBar: some View {
        HStack(spacing: 10) {
            Text(verbatim: Format.bytes(Int64(model.text.utf8.count)))
            if model.isDirty {
                Text("未保存")
                    .foregroundStyle(.orange)
            } else if model.savedAt != nil {
                Text("已保存")
                    .foregroundStyle(.green)
            }
            Spacer()
            Text(verbatim: "UTF-8")
        }
        .font(.caption)
        .foregroundStyle(.secondary)
        .padding(.horizontal)
        .padding(.vertical, 6)
        .background(.bar)
    }

    private var saveErrorPresented: Binding<Bool> {
        Binding(get: { model.saveError != nil }, set: { if !$0 { model.saveError = nil } })
    }
}

@MainActor
@Observable
fileprivate final class FilesEditorModel {
    enum Phase: Equatable {
        case loading
        case loaded
        case failed(String)
    }

    let client: KomariClient
    let uuid: String
    let path: String
    let knownSize: Int64?

    private(set) var phase: Phase = .loading
    var text = ""
    private(set) var original = ""
    private(set) var isSaving = false
    private(set) var savedAt: Date?
    var saveError: String?
    @ObservationIgnored private var loadStarted = false

    init(client: KomariClient, uuid: String, path: String, knownSize: Int64?) {
        self.client = client
        self.uuid = uuid
        self.path = path
        self.knownSize = knownSize
    }

    var isDirty: Bool { phase == .loaded && text != original }
    var canSave: Bool { isDirty && !isSaving }

    func load() async {
        guard phase == .loading, !loadStarted else { return }
        loadStarted = true
        if let knownSize, knownSize > FilesAPI.maxEditableBytes {
            phase = .failed(FilesError.tooLarge.localizedDescription)
            return
        }
        do {
            let content = try await FilesAPI.readText(client, uuid: uuid, path: path)
            text = content
            original = content
            phase = .loaded
        } catch is CancellationError {
            loadStarted = false
        } catch {
            phase = .failed(error.localizedDescription)
        }
    }

    func save() async {
        guard canSave else { return }
        isSaving = true
        let snapshot = text
        do {
            try await FilesAPI.write(client, uuid: uuid, path: path, content: snapshot)
            original = snapshot
            savedAt = Date()
        } catch is CancellationError {
        } catch {
            saveError = error.localizedDescription
        }
        isSaving = false
    }
}

/// 等宽文本编辑区。用 UITextView 而不是 SwiftUI TextEditor：TextEditor 无法关闭“智能标点”，
/// 输入的 " ' -- 会被替换成弯引号、破折号，直接改坏配置文件。
private struct FilesCodeTextView: UIViewRepresentable {
    @Binding var text: String

    func makeCoordinator() -> Coordinator {
        Coordinator(text: $text)
    }

    func makeUIView(context: Context) -> UITextView {
        let view = UITextView()
        view.delegate = context.coordinator
        view.font = UIFontMetrics(forTextStyle: .footnote).scaledFont(for: UIFont.monospacedSystemFont(ofSize: 13, weight: .regular))
        view.adjustsFontForContentSizeCategory = true
        view.autocorrectionType = .no
        view.autocapitalizationType = .none
        view.spellCheckingType = .no
        view.smartQuotesType = .no
        view.smartDashesType = .no
        view.smartInsertDeleteType = .no
        view.keyboardDismissMode = .interactive
        view.alwaysBounceVertical = true
        view.isFindInteractionEnabled = true
        view.textContainerInset = UIEdgeInsets(top: 10, left: 8, bottom: 10, right: 8)
        view.backgroundColor = .systemBackground
        view.text = text
        return view
    }

    func updateUIView(_ view: UITextView, context: Context) {
        context.coordinator.text = $text
        if view.text != text {
            view.text = text
        }
    }

    final class Coordinator: NSObject, UITextViewDelegate {
        var text: Binding<String>

        init(text: Binding<String>) {
            self.text = text
        }

        func textViewDidChange(_ textView: UITextView) {
            text.wrappedValue = textView.text ?? ""
        }
    }
}
