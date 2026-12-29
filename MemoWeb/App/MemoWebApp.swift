import SwiftUI
import SwiftData

@main
struct MemoWebApp: App {
    @AppStorage("theme_color") private var themeColorRaw = AppThemeColor.ocean.rawValue
    @AppStorage("appearance_mode") private var appearanceRaw = AppearanceMode.system.rawValue
    @StateObject private var toastCenter = ToastCenter()

    private var theme: AppThemeColor {
        AppThemeColor(rawValue: themeColorRaw) ?? .ocean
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
            RootShellView(theme: theme)
                .tint(theme.primary)
                .preferredColorScheme(preferredScheme)
                .environmentObject(toastCenter)
                .memoToastHost()
                .onAppear {
                    SampleData.seedIfNeeded(context: sharedModelContainer.mainContext)
                }
        }
        .modelContainer(sharedModelContainer)
    }
}

/// Pure native SwiftUI `TabView` following LiLite's architecture:
/// - Zero freezes or UIKit navigation teardown bugs
/// - Automatic system Liquid Glass TabBar on iOS 26+
/// - Automatic scroll-edge glass and smooth native transitions
struct RootShellView: View {
    let theme: AppThemeColor

    @State private var selectedTab: MemoTab = .home
    @State private var showAddSheet = false

    var body: some View {
        TabView(selection: $selectedTab) {
            HomeView(theme: theme, showAddSheet: $showAddSheet)
                .tabItem {
                    Label("发现", systemImage: "sparkles")
                }
                .tag(MemoTab.home)

            CollectionsView(theme: theme)
                .tabItem {
                    Label("合集", systemImage: "square.stack.3d.up")
                }
                .tag(MemoTab.collections)

            SettingsView()
                .tabItem {
                    Label("设置", systemImage: "gearshape")
                }
                .tag(MemoTab.settings)
        }
        .sheet(isPresented: $showAddSheet) {
            AddLinkSheet(theme: theme)
        }
    }
}
