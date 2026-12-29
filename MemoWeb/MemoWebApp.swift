import SwiftUI
import SwiftData

@main
struct MemoWebApp: App {
    @AppStorage("theme_color") private var themeColorRaw = AppThemeColor.ocean.rawValue
    @AppStorage("appearance_mode") private var appearanceRaw = AppearanceMode.system.rawValue

    private var themeColor: Color {
        (AppThemeColor(rawValue: themeColorRaw) ?? .ocean).color
    }

    private var preferredScheme: ColorScheme? {
        (AppearanceMode(rawValue: appearanceRaw) ?? .system).colorScheme
    }

    var sharedModelContainer: ModelContainer = {
        let schema = Schema([WebItem.self])
        let configuration = ModelConfiguration(schema: schema, isStoredInMemoryOnly: false)
        do {
            return try ModelContainer(for: schema, configurations: [configuration])
        } catch {
            fatalError("Could not create ModelContainer: \(error)")
        }
    }()

    var body: some Scene {
        WindowGroup {
            MainTabView()
                .tint(themeColor)
                .preferredColorScheme(preferredScheme)
                .onAppear {
                    SampleData.seedIfNeeded(context: sharedModelContainer.mainContext)
                }
        }
        .modelContainer(sharedModelContainer)
    }
}
