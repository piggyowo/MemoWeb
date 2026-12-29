import SwiftUI
import SwiftData

struct HomeView: View {
    @Environment(\.modelContext) private var modelContext
    @EnvironmentObject private var toastCenter: ToastCenter
    @Query(sort: \WebItem.createdAt, order: .reverse) private var items: [WebItem]

    let theme: AppThemeColor
    @Binding var showAddSheet: Bool

    @State private var searchText = ""
    @State private var selectedType: WebItemType? = nil
    @State private var showUnreadOnly = false
    @State private var selectedItem: WebItem?

    private var activeItems: [WebItem] {
        items.filter { !$0.isArchived }
    }

    private var unreadCount: Int {
        activeItems.filter { !$0.isRead }.count
    }

    private var filteredItems: [WebItem] {
        activeItems.filter { item in
            if let selectedType, item.itemType != selectedType { return false }
            if showUnreadOnly && item.isRead { return false }
            let trimmed = searchText.trimmingCharacters(in: .whitespaces)
            if !trimmed.isEmpty {
                let q = trimmed.lowercased()
                return item.title.lowercased().contains(q)
                    || item.oneLineSummary.lowercased().contains(q)
                    || item.domain.lowercased().contains(q)
                    || item.tags.contains(where: { $0.lowercased().contains(q) })
            }
            return true
        }
    }

    private var reviewItems: [WebItem] {
        let unread = activeItems.filter { !$0.isRead }
        return Array(unread.sorted { ($0.lastReviewedAt ?? $0.createdAt) < ($1.lastReviewedAt ?? $1.createdAt) }.prefix(5))
    }

    private var greeting: String {
        let hour = Calendar.current.component(.hour, from: Date())
        switch hour {
        case 5..<12: return "早上好"
        case 12..<18: return "下午好"
        default: return "晚上好"
        }
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                LazyVStack(alignment: .leading, spacing: 18) {
                    if searchText.isEmpty && !reviewItems.isEmpty {
                        reviewCarousel
                    }

                    filterStrip

                    if filteredItems.isEmpty {
                        emptyState
                    } else {
                        LazyVStack(spacing: 14) {
                            ForEach(filteredItems) { item in
                                Button {
                                    Haptics.light()
                                    item.lastReviewedAt = Date()
                                    selectedItem = item
                                } label: {
                                    AdaptiveWebCard(item: item)
                                }
                                .buttonStyle(ScalePressButtonStyle(scale: 0.985))
                                .contextMenu {
                                    Button {
                                        toggleRead(item)
                                    } label: {
                                        Label(item.isRead ? "标记为未读" : "标记为已读", systemImage: item.isRead ? "circle" : "checkmark.circle")
                                    }
                                    Button {
                                        toggleFavorite(item)
                                    } label: {
                                        Label(item.isFavorite ? "取消收藏" : "加入收藏", systemImage: item.isFavorite ? "heart.slash" : "heart")
                                    }
                                    Button {
                                        archiveItem(item)
                                    } label: {
                                        Label("归档", systemImage: "archivebox")
                                    }
                                    Divider()
                                    Button(role: .destructive) {
                                        deleteItem(item)
                                    } label: {
                                        Label("删除", systemImage: "trash")
                                    }
                                }
                            }
                        }
                        .padding(.horizontal, MemoTokens.Space.md)
                    }

                    Spacer(minLength: MemoTokens.Space.tabBarBottomInset)
                }
                .padding(.top, 8)
            }
            .background(Color(.systemGroupedBackground))
            .navigationTitle("MemoWeb")
            .navigationBarTitleDisplayMode(.large)
            .searchable(text: $searchText, prompt: "搜索标题、摘要、标签或网站…")
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        Haptics.medium()
                        showAddSheet = true
                    } label: {
                        Image(systemName: "plus")
                            .font(.system(size: 16, weight: .semibold))
                    }
                    .accessibilityLabel("收藏新网站")
                }
            }
            .sheet(item: $selectedItem) { item in
                ItemDetailView(item: item, theme: theme)
            }
        }
    }

    private var heroHeader: some View {
        HStack(alignment: .center) {
            VStack(alignment: .leading, spacing: 4) {
                Text("\(greeting)，欢迎回来")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(theme.primary)
                Text("MemoWeb")
                    .font(.system(size: 32, weight: .bold, design: .rounded))
                    .foregroundStyle(.primary)
            }

            Spacer()

            Button {
                Haptics.soft()
                withAnimation(MemoTokens.Motion.snappy) {
                    showUnreadOnly.toggle()
                }
                toastCenter.show(showUnreadOnly ? "已切换为仅看未读" : "显示全部内容", icon: showUnreadOnly ? "line.3.horizontal.decrease.circle.fill" : "sparkles", duration: 1.8)
            } label: {
                HStack(spacing: 5) {
                    Image(systemName: showUnreadOnly ? "tray.full.fill" : "tray")
                        .font(.system(size: 13, weight: .semibold))
                    Text("\(unreadCount) 未读")
                        .font(.system(size: 12.5, weight: .semibold))
                }
                .foregroundStyle(showUnreadOnly ? .white : .primary)
                .padding(.horizontal, 12)
                .padding(.vertical, 8)
                .background {
                    if showUnreadOnly {
                        Capsule().fill(theme.gradient)
                    } else {
                        Capsule().fill(.ultraThinMaterial)
                    }
                }
                .overlay(Capsule().strokeBorder(Color.white.opacity(showUnreadOnly ? 0.25 : 0.35), lineWidth: 0.8))
            }
            .buttonStyle(ScalePressButtonStyle(scale: 0.94))
        }
        .padding(.horizontal, MemoTokens.Space.md)
    }

    private var reviewCarousel: some View {
        VStack(alignment: .leading, spacing: 11) {
            HStack {
                Label("今日重温", systemImage: "sparkles")
                    .font(.headline.weight(.bold))
                Spacer()
                Text("让好内容不再吃灰")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            .padding(.horizontal, MemoTokens.Space.md)

            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 12) {
                    ForEach(reviewItems) { item in
                        Button {
                            Haptics.light()
                            item.lastReviewedAt = Date()
                            selectedItem = item
                        } label: {
                            ReviewSpotlightCard(item: item)
                        }
                        .buttonStyle(ScalePressButtonStyle(scale: 0.97))
                    }
                }
                .padding(.horizontal, MemoTokens.Space.md)
                .padding(.vertical, 2)
            }
        }
    }

    private var filterStrip: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                filterPill(title: "全部", icon: "square.grid.2x2.fill", tint: theme.primary, selected: selectedType == nil) {
                    selectedType = nil
                }
                ForEach(WebItemType.allCases) { type in
                    filterPill(title: type.label, icon: type.systemImage, tint: type.tintColor, selected: selectedType == type) {
                        selectedType = (selectedType == type) ? nil : type
                    }
                }
            }
            .padding(.horizontal, MemoTokens.Space.md)
        }
    }

    private func filterPill(title: String, icon: String, tint: Color, selected: Bool, action: @escaping () -> Void) -> some View {
        Button {
            Haptics.soft()
            withAnimation(MemoTokens.Motion.snappy) { action() }
        } label: {
            HStack(spacing: 5) {
                Image(systemName: icon)
                    .font(.system(size: 11, weight: .semibold))
                Text(title)
                    .font(.system(size: 13, weight: .semibold))
            }
            .foregroundStyle(selected ? .white : .primary)
            .padding(.horizontal, 14)
            .padding(.vertical, 8.5)
            .background {
                if selected {
                    Capsule().fill(tint)
                } else {
                    Capsule().fill(.ultraThinMaterial)
                }
            }
            .overlay(
                Capsule()
                    .strokeBorder(selected ? Color.white.opacity(0.28) : Color.primary.opacity(0.07), lineWidth: 0.8)
            )
            .shadow(color: selected ? tint.opacity(0.32) : .clear, radius: 8, x: 0, y: 4)
        }
        .buttonStyle(ScalePressButtonStyle(scale: 0.94))
    }

    private var emptyState: some View {
        VStack(spacing: 14) {
            ZStack {
                Circle()
                    .fill(theme.primary.opacity(0.12))
                    .frame(width: 78, height: 78)
                Image(systemName: searchText.isEmpty ? "tray" : "magnifyingglass")
                    .font(.system(size: 32, weight: .semibold))
                    .foregroundStyle(theme.primary)
            }
            Text(searchText.isEmpty ? "还没有收藏卡片" : "没有找到匹配内容")
                .font(.headline)
            Text(searchText.isEmpty ? "点右下角「+」丢个链接进来，自动帮你整理成卡片。" : "试试换个关键词，或者切回「全部」类型。")
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
                .padding(.horizontal, 36)
            if searchText.isEmpty {
                Button {
                    showAddSheet = true
                } label: {
                    Label("添加第一个网站", systemImage: "plus")
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(.white)
                        .padding(.horizontal, 20)
                        .padding(.vertical, 11)
                        .background(Capsule().fill(theme.gradient))
                }
                .buttonStyle(ScalePressButtonStyle())
            }
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 54)
    }

    private func toggleRead(_ item: WebItem) {
        Haptics.success()
        withAnimation(MemoTokens.Motion.snappy) { item.isRead.toggle() }
        try? modelContext.save()
        toastCenter.show(item.isRead ? "已标记为已读" : "已标回未读", icon: "checkmark.circle.fill", undoTitle: "撤销") {
            item.isRead.toggle()
            try? modelContext.save()
        }
    }

    private func toggleFavorite(_ item: WebItem) {
        Haptics.light()
        withAnimation(MemoTokens.Motion.snappy) { item.isFavorite.toggle() }
        try? modelContext.save()
        toastCenter.show(item.isFavorite ? "已加入收藏" : "已取消收藏", icon: item.isFavorite ? "heart.fill" : "heart.slash")
    }

    private func archiveItem(_ item: WebItem) {
        Haptics.medium()
        withAnimation(MemoTokens.Motion.snappy) { item.isArchived = true }
        try? modelContext.save()
        toastCenter.show("已归档到「合集 → 归档」", icon: "archivebox.fill", undoTitle: "撤销") {
            withAnimation(MemoTokens.Motion.snappy) { item.isArchived = false }
            try? modelContext.save()
        }
    }

    private func deleteItem(_ item: WebItem) {
        let snapshot = WebItemDTO(from: item)
        Haptics.warning()
        withAnimation(MemoTokens.Motion.snappy) { modelContext.delete(item) }
        try? modelContext.save()
        toastCenter.show("已删除卡片", icon: "trash.fill", undoTitle: "撤销") {
            modelContext.insert(snapshot.toModel())
            try? modelContext.save()
        }
    }
}
