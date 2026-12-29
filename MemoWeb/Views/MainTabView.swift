import SwiftUI

struct MainTabView: View {
    @State private var selectedTab = 0
    @State private var showAddSheet = false

    var body: some View {
        ZStack(alignment: .bottomTrailing) {
            TabView(selection: $selectedTab) {
                HomeView(showAddSheet: $showAddSheet)
                    .tabItem {
                        Label("发现", systemImage: selectedTab == 0 ? "sparkles" : "sparkles")
                    }
                    .tag(0)

                CollectionsView()
                    .tabItem {
                        Label("合集", systemImage: selectedTab == 1 ? "square.stack.3d.up.fill" : "square.stack.3d.up")
                    }
                    .tag(1)

                SettingsView()
                    .tabItem {
                        Label("设置", systemImage: selectedTab == 2 ? "gearshape.fill" : "gearshape")
                    }
                    .tag(2)
            }

            if selectedTab != 2 {
                Button {
                    Haptics.medium()
                    showAddSheet = true
                } label: {
                    Image(systemName: "plus")
                        .font(.system(size: 22, weight: .bold))
                        .foregroundStyle(.white)
                        .frame(width: 58, height: 58)
                        .background(
                            Circle()
                                .fill(Color.accentColor)
                                .shadow(color: Color.accentColor.opacity(0.38), radius: 14, x: 0, y: 7)
                        )
                }
                .padding(.trailing, 20)
                .padding(.bottom, 64)
                .accessibilityLabel("收藏新网站")
            }
        }
        .sheet(isPresented: $showAddSheet) {
            AddLinkSheet()
        }
    }
}
