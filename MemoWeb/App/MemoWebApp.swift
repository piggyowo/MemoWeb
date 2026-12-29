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
                .onAppear {
                    SampleData.seedIfNeeded(context: sharedModelContainer.mainContext)
                }
        }
        .modelContainer(sharedModelContainer)
    }
}

struct RootShellView: View {
    @EnvironmentObject private var toastCenter: ToastCenter
    let theme: AppThemeColor

    @State private var selectedTab: MemoTab = .home
    @State private var showAddSheet = false

    var body: some View {
        ZStack(alignment: .bottom) {
            AmbientBackground(theme: theme)

            // Keep all three NavigationStack tabs alive in memory to eliminate
            // UISearchController/NavigationStack teardown freezes and preserve scroll state.
            ZStack {
                HomeView(theme: theme, showAddSheet: $showAddSheet)
                    .opacity(selectedTab == .home ? 1 : 0)
                    .allowsHitTesting(selectedTab == .home)
                    .accessibilityHidden(selectedTab != .home)

                CollectionsView(theme: theme)
                    .opacity(selectedTab == .collections ? 1 : 0)
                    .allowsHitTesting(selectedTab == .collections)
                    .accessibilityHidden(selectedTab != .collections)

                SettingsView()
                    .opacity(selectedTab == .settings ? 1 : 0)
                    .allowsHitTesting(selectedTab == .settings)
                    .accessibilityHidden(selectedTab != .settings)
            }

            VStack(spacing: 10) {
                if let message = toastCenter.current {
                    ToastBannerView(message: message, theme: theme) {
                        toastCenter.dismiss()
                    }
                    .transition(.move(edge: .bottom).combined(with: .opacity))
                }

                FloatingTabBar(selectedTab: $selectedTab, theme: theme) {
                    showAddSheet = true
                }
            }
        }
        .sheet(isPresented: $showAddSheet) {
            AddLinkSheet(theme: theme)
        }
    }
}
