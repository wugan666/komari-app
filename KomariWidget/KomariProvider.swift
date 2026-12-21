import Foundation
import WidgetKit

struct WidgetNodeRow: Identifiable, Hashable {
    let id: String
    let name: String
    let region: String
    let online: Bool
    let cpu: Double
    let ram: Double
    let netIn: Double
    let netOut: Double
}

struct KomariEntry: TimelineEntry {
    let date: Date
    let instanceName: String
    let online: Int
    let total: Int
    let upload: Double
    let download: Double
    let rows: [WidgetNodeRow]
    let error: String?

    static let placeholder = KomariEntry(
        date: Date(),
        instanceName: "Komari",
        online: 5,
        total: 6,
        upload: 1_250_000,
        download: 3_400_000,
        rows: placeholderRows(),
        error: nil
    )

    private static func placeholderRows() -> [WidgetNodeRow] {
        var rows: [WidgetNodeRow] = []
        for index in 1...8 {
            let value = Double(index)
            let cpu: Double = (value * 9).truncatingRemainder(dividingBy: 80)
            let ram: Double = (value * 13).truncatingRemainder(dividingBy: 90) / 100
            rows.append(WidgetNodeRow(id: String(index), name: "Server " + String(index), region: "🌐",
                                      online: index != 6, cpu: cpu, ram: ram,
                                      netIn: value * 120_000, netOut: value * 40_000))
        }
        return rows
    }
}

struct KomariProvider: AppIntentTimelineProvider {
    func placeholder(in context: Context) -> KomariEntry { .placeholder }

    func snapshot(for configuration: SelectInstanceIntent, in context: Context) async -> KomariEntry {
        context.isPreview ? .placeholder : await load(configuration)
    }

    func timeline(for configuration: SelectInstanceIntent, in context: Context) async -> Timeline<KomariEntry> {
        let entry = await load(configuration)
        return Timeline(entries: [entry], policy: .after(Date().addingTimeInterval(15 * 60)))
    }

    private func load(_ configuration: SelectInstanceIntent) async -> KomariEntry {
        let list = InstanceStore.load()
        let wanted = configuration.instance?.id ?? InstanceStore.selectedID?.uuidString
        guard let instance = list.first(where: { $0.id.uuidString == wanted }) ?? list.first else {
            return KomariEntry(date: Date(), instanceName: "Komari", online: 0, total: 0, upload: 0, download: 0, rows: [],
                               error: String(localized: "请先在 App 中添加面板"))
        }
        let client = InstanceStore.client(for: instance)
        do {
            async let nodesRequest = client.nodes()
            async let statusRequest = client.latestStatus()
            let (nodes, status) = try await (nodesRequest, statusRequest)
            let rows = nodes.map { node -> WidgetNodeRow in
                let item = status[node.uuid]
                return WidgetNodeRow(id: node.uuid, name: node.displayName, region: node.region ?? "",
                                     online: item?.isOnline ?? false, cpu: item?.cpu ?? 0, ram: item?.ramFraction ?? 0,
                                     netIn: item?.net_in ?? 0, netOut: item?.net_out ?? 0)
            }
            let sorted = rows.filter(\.online) + rows.filter { !$0.online }
            return KomariEntry(date: Date(), instanceName: instance.displayName,
                               online: rows.filter(\.online).count, total: rows.count,
                               upload: rows.map(\.netOut).reduce(0, +), download: rows.map(\.netIn).reduce(0, +),
                               rows: sorted, error: nil)
        } catch {
            return KomariEntry(date: Date(), instanceName: instance.displayName, online: 0, total: 0, upload: 0, download: 0,
                               rows: [], error: error.localizedDescription)
        }
    }
}
