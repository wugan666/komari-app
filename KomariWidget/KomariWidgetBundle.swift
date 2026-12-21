import SwiftUI
import WidgetKit

@main
struct KomariWidgetBundle: WidgetBundle {
    var body: some Widget {
        KomariOverviewWidget()
    }
}

struct KomariOverviewWidget: Widget {
    var body: some WidgetConfiguration {
        AppIntentConfiguration(kind: "KomariOverview", intent: SelectInstanceIntent.self, provider: KomariProvider()) { entry in
            KomariWidgetView(entry: entry)
                .containerBackground(.fill.tertiary, for: .widget)
        }
        .configurationDisplayName("Komari")
        .description("服务器在线数量、网速和负载。")
        .supportedFamilies([.systemSmall, .systemMedium, .systemLarge])
    }
}
