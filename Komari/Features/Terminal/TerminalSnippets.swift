import SwiftUI

/// 本地保存的命令片段（以 JSON 存在 @AppStorage("terminal.snippets")）
struct TerminalSnippet: Codable, Identifiable, Hashable {
    var id: UUID
    var name: String
    var command: String

    init(id: UUID = UUID(), name: String, command: String) {
        self.id = id
        self.name = name
        self.command = command
    }

    /// 菜单里显示的名称：没有名称时取命令第一行
    var title: String {
        let trimmed = name.trimmingCharacters(in: .whitespacesAndNewlines)
        if !trimmed.isEmpty { return trimmed }
        let firstLine = command.split(whereSeparator: { $0.isNewline }).first.map(String.init) ?? command
        return firstLine.count > 40 ? String(firstLine.prefix(40)) + "…" : firstLine
    }

    static func decode(_ storage: String) -> [TerminalSnippet] {
        guard let data = storage.data(using: .utf8),
              let list = try? JSONDecoder().decode([TerminalSnippet].self, from: data) else { return [] }
        return list
    }

    static func encode(_ list: [TerminalSnippet]) -> String {
        guard let data = try? JSONEncoder().encode(list),
              let text = String(data: data, encoding: .utf8) else { return "[]" }
        return text
    }
}

/// 管理命令片段：新增、运行、删除。
struct TerminalSnippetsSheet: View {
    @Binding var storage: String
    let onRun: (TerminalSnippet) -> Void

    @Environment(\.dismiss) private var dismiss
    @State private var name = ""
    @State private var command = ""

    private var snippets: [TerminalSnippet] { TerminalSnippet.decode(storage) }

    private var canAdd: Bool {
        !command.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    var body: some View {
        NavigationStack {
            List {
                Section {
                    TextField("名称（可选）", text: $name)
                    TextField("命令", text: $command, axis: .vertical)
                        .font(.system(.body, design: .monospaced))
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled()
                        .lineLimit(1...6)
                    Button {
                        add()
                    } label: {
                        Label("保存命令", systemImage: "plus.circle.fill")
                    }
                    .disabled(!canAdd)
                } header: {
                    Text("新建")
                }

                Section {
                    let list = snippets
                    if list.isEmpty {
                        Text("还没有保存的命令")
                            .foregroundStyle(.secondary)
                    }
                    ForEach(list) { snippet in
                        Button {
                            onRun(snippet)
                            dismiss()
                        } label: {
                            VStack(alignment: .leading, spacing: 3) {
                                Text(verbatim: snippet.title)
                                    .foregroundStyle(.primary)
                                Text(verbatim: snippet.command)
                                    .font(.caption.monospaced())
                                    .foregroundStyle(.secondary)
                                    .lineLimit(2)
                            }
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                    }
                    .onDelete(perform: delete)
                } header: {
                    Text("已保存")
                } footer: {
                    Text("点按运行，左滑删除。运行时会在命令末尾自动发送回车。")
                }
            }
            .navigationTitle("命令片段")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("完成") { dismiss() }
                }
            }
        }
    }

    private func add() {
        let trimmedCommand = command.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmedCommand.isEmpty else { return }
        var list = snippets
        list.append(TerminalSnippet(name: name.trimmingCharacters(in: .whitespacesAndNewlines), command: trimmedCommand))
        storage = TerminalSnippet.encode(list)
        name = ""
        command = ""
    }

    private func delete(at offsets: IndexSet) {
        var list = snippets
        list.remove(atOffsets: offsets)
        storage = TerminalSnippet.encode(list)
    }
}
