import Foundation
import Observation

/// 当前实例的节点列表与实时状态：前台时每 2 秒刷新一次状态，每分钟刷新一次节点信息。
@MainActor
@Observable
final class NodeStore {
    let client: KomariClient
    private(set) var nodes: [Node] = []
    private(set) var status: [String: NodeStatus] = [:]
    private(set) var isLoading = true
    private(set) var error: String?
    private(set) var lastUpdate: Date?
    var onUnauthorized: (() -> Void)?

    private var pollTask: Task<Void, Never>?
    private var nodesFetchedAt = Date.distantPast

    init(client: KomariClient) {
        self.client = client
    }

    func start() {
        guard pollTask == nil else { return }
        pollTask = Task { [weak self] in
            while !Task.isCancelled {
                await self?.refresh()
                try? await Task.sleep(for: .seconds(2))
            }
        }
    }

    func stop() {
        pollTask?.cancel()
        pollTask = nil
    }

    func refresh(forceNodes: Bool = false) async {
        do {
            if forceNodes || nodes.isEmpty || Date().timeIntervalSince(nodesFetchedAt) > 60 {
                nodes = try await client.nodes()
                nodesFetchedAt = Date()
            }
            status = try await client.latestStatus()
            error = nil
            lastUpdate = Date()
        } catch is CancellationError {
            return
        } catch let failure as KomariError where failure == .unauthorized {
            error = failure.localizedDescription
            onUnauthorized?()
        } catch {
            self.error = error.localizedDescription
        }
        isLoading = false
    }

    func node(_ uuid: String) -> Node? { nodes.first { $0.uuid == uuid } }
    func status(for uuid: String) -> NodeStatus? { status[uuid] }

    var groups: [String] {
        Array(Set(nodes.compactMap { $0.group }.filter { !$0.isEmpty })).sorted()
    }

    var onlineCount: Int { nodes.filter { status[$0.uuid]?.isOnline == true }.count }
    var totalUpload: Double { nodes.compactMap { status[$0.uuid]?.net_out }.reduce(0, +) }
    var totalDownload: Double { nodes.compactMap { status[$0.uuid]?.net_in }.reduce(0, +) }
}
