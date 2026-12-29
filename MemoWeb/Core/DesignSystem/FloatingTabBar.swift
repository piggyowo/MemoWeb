import SwiftUI

enum MemoTab: Int, CaseIterable, Identifiable {
    case home = 0
    case collections = 1
    case settings = 2

    var id: Int { rawValue }

    var label: String {
        switch self {
        case .home: return "发现"
        case .collections: return "合集"
        case .settings: return "设置"
        }
    }

    var systemImage: String {
        switch self {
        case .home: return "sparkles"
        case .collections: return "square.stack.3d.up"
        case .settings: return "gearshape"
        }
    }

    var selectedImage: String {
        switch self {
        case .home: return "sparkles"
        case .collections: return "square.stack.3d.up.fill"
        case .settings: return "gearshape.fill"
        }
    }
}

struct FloatingTabBar: View {
    @Environment(\.colorScheme) private var colorScheme
    @Namespace private var tabNamespace

    @Binding var selectedTab: MemoTab
    let theme: AppThemeColor
    let onAddTap: () -> Void

    var body: some View {
        HStack(spacing: 12) {
            HStack(spacing: 4) {
                ForEach(MemoTab.allCases) { tab in
                    let isSelected = selectedTab == tab
                    Button {
                        guard selectedTab != tab else { return }
                        Haptics.soft()
                        withAnimation(MemoTokens.Motion.snappy) {
                            selectedTab = tab
                        }
                    } label: {
                        HStack(spacing: 6) {
                            Image(systemName: isSelected ? tab.selectedImage : tab.systemImage)
                                .font(.system(size: 16, weight: .semibold))
                            if isSelected {
                                Text(tab.label)
                                    .font(.system(size: 13.5, weight: .semibold))
                                    .lineLimit(1)
                            }
                        }
                        .foregroundStyle(isSelected ? theme.primary : .secondary)
                        .padding(.horizontal, isSelected ? 16 : 14)
                        .frame(height: 44)
                        .background {
                            if isSelected {
                                Capsule()
                                    .fill(theme.primary.opacity(colorScheme == .dark ? 0.24 : 0.14))
                                    .matchedGeometryEffect(id: "ACTIVE_TAB_PILL", in: tabNamespace)
                            }
                        }
                        .contentShape(Capsule())
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(6)
            .glassCard(cornerRadius: MemoTokens.Radius.tabBar, opacity: 0.62)

            Button {
                Haptics.medium()
                onAddTap()
            } label: {
                Image(systemName: "plus")
                    .font(.system(size: 21, weight: .bold))
                    .foregroundStyle(.white)
                    .frame(width: 56, height: 56)
                    .background(Circle().fill(theme.gradient))
                    .overlay(
                        Circle()
                            .strokeBorder(Color.white.opacity(0.38), lineWidth: 1)
                    )
                    .shadow(color: theme.primary.opacity(0.42), radius: 14, x: 0, y: 7)
            }
            .buttonStyle(ScalePressButtonStyle(scale: 0.90))
            .accessibilityLabel("收藏新网站")
        }
        .padding(.horizontal, 18)
        .padding(.bottom, 10)
    }
}
