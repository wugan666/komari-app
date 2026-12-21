import AppIntents
import WidgetKit

struct InstanceEntity: AppEntity {
    let id: String
    let name: String

    static let typeDisplayRepresentation = TypeDisplayRepresentation(name: "面板")
    static let defaultQuery = InstanceQuery()

    var displayRepresentation: DisplayRepresentation { DisplayRepresentation(title: "\(name)") }

    init(_ instance: Instance) {
        id = instance.id.uuidString
        name = instance.displayName
    }
}

struct InstanceQuery: EntityQuery {
    func entities(for identifiers: [InstanceEntity.ID]) async throws -> [InstanceEntity] {
        InstanceStore.load().filter { identifiers.contains($0.id.uuidString) }.map(InstanceEntity.init)
    }

    func suggestedEntities() async throws -> [InstanceEntity] {
        InstanceStore.load().map(InstanceEntity.init)
    }

    func defaultResult() async -> InstanceEntity? {
        let list = InstanceStore.load()
        let selected = InstanceStore.selectedID
        return (list.first { $0.id == selected } ?? list.first).map(InstanceEntity.init)
    }
}

struct SelectInstanceIntent: WidgetConfigurationIntent {
    static let title: LocalizedStringResource = "选择面板"
    static let description = IntentDescription("选择要显示的 Komari 面板。")

    @Parameter(title: "面板")
    var instance: InstanceEntity?
}
