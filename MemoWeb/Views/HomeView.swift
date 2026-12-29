import SwiftUI
import SwiftData

struct HomeView: View {
    @Environment(\.modelContext) private var modelContext
    @Query(sort: \WebItem.createdAt, order: .reverse) private var items: [WebItem]

    @Binding var showAddSheet: Bool
    @State private var searchText = ""
    @State private var selectedType: WebItemType? = nil
    @State private var showUnreadOnly = false
    @State private var selectedItem: WebItem?

    private var filteredItems: [WebItem] {
        items.filter { item in
            if item.isArchived { return false }
            if let selectedType, item.itemType != selectedType { return false }
            if showUnreadOnly && item.isRead { return false }
            if !searchText.trimmingCharacters(in: .whitespaces).isEmpty {
                let q = searchText.lowercased()
                let match = item.title.lowercased().contains(q)
                    || item.oneLineSummary.lowercased().contains(q)
                    || item.domain.lowercased().contains(q)
                    || item.tags.contains(where: { $0.lowercased().contains(q) })
                if !match { return false }
            }
            return true
        }
    }

    private var reviewItems: [WebItem] {
        let unread = items.filter { !$0.isRead && !$0.isArchived }
        let sorted = unread.sorted { ($0.lastReviewedAt ?? $0.createdAt) < ($1.lastReviewedAt ?? $1.createdAt) }
        return Array(sorted.prefix(5))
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
                        reviewSection
                    }

                    filterBar

                    if filteredItems.isEmpty {
                        emptyState
                    } else {
                        LazyVStack(spacing: 14) {
                            ForEach(filteredItems) { item in
                                AdaptiveWebCard(item: item)
                                    .contentShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
                                    .onTapGesture {
                                        Haptics.light()
                                        item.lastReviewedAt = Date()
                                        selectedItem = item
                                    }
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
                        .padding(.horizontal, 16)
                    }

                    Spacer(minLength: 92)
                }
                .padding(.top, 6)
            }
            .background(Color(.systemGroupedBackground))
            .navigationTitle("MemoWeb")
            .navigationBarTitleDisplayMode(.large)
            .searchable(text: $searchText, prompt: "搜索标题、摘要、标签或网站…")
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Text("\(greeting) · 未读 \(items.filter { !$0.isRead && !$0.isArchived }.count)")
                        .font(.caption.weight(.medium))
                        .foregroundStyle(.secondary)
                        .padding(.horizontal, 10)
                        .padding(.vertical, 5)
                        .background(Capsule().fill(.ultraThinMaterial))
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        Haptics.light()
                        withAnimation(.spring(response: 0.32, dampingFraction: 0.8)) {
                            showUnreadOnly.toggle()
                        }
                    } label: {
                        Image(systemName: showUnreadOnly ? "line.3.horizontal.decrease.circle.fill" : "line.3.horizontal.decrease.circle")
                            .font(.title3)
                    }
                    .accessibilityLabel("只看未读")
                }
            }
            .sheet(item: $selectedItem) { item in
                ItemDetailView(item: item)
            }
        }
    }

    private var reviewSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Label("今日重温", systemImage: "sparkles")
                    .font(.headline)
                Spacer()
                Text("别让好内容吃灰")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            .padding(.horizontal, 16)

            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 12) {
                    ForEach(reviewItems) { item in
                        ReviewSpotlightCard(item: item)
                            .onTapGesture {
                                Haptics.light()
                                item.lastReviewedAt = Date()
                                selectedItem = item
                            }
                    }
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 2)
            }
        }
    }

    private var filterBar: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                filterChip(title: "全部", systemImage: "square.grid.2x2", isSelected: selectedType == nil) {
                    selectedType = nil
                }
                ForEach(WebItemType.allCases) { type in
                    filterChip(
                        title: type.label,
                        systemImage: type.systemImage,
                        tint: type.tintColor,
                        isSelected: selectedType == type
                    ) {
                        selectedType = (selectedType == type) ? nil : type
                    }
                }
            }
            .padding(.horizontal, 16)
        }
    }

    private func filterChip(title: String, systemImage: String, tint: Color = .accentColor, isSelected: Bool, action: @escaping () -> Void) -> some View {
        Button {
            Haptics.light()
            withAnimation(.spring(response: 0.28, dampingFraction: 0.82)) {
                action()
            }
        } label: {
            HStack(spacing: 5) {
                Image(systemName: systemImage)
                    .font(.system(size: 11, weight: .semibold))
                Text(title)
                    .font(.system(size: 13, weight: .semibold))
            }
            .foregroundStyle(isSelected ? .white : .primary)
            .padding(.horizontal, 13)
            .padding(.vertical, 8)
            .background(
                Capsule()
                    .fill(isSelected ? tint : Color(.secondarySystemGroupedBackground))
            )
            .overlay(
                Capsule()
                    .strokeBorder(isSelected ? Color.clear : Color.primary.opacity(0.06), lineWidth: 0.8)
            )
        }
        .buttonStyle(.plain)
    }

    private var emptyState: some View {
        VStack(spacing: 14) {
            Image(systemName: "tray")
                .font(.system(size: 42))
                .foregroundStyle(.tertiary)
            Text(searchText.isEmpty ? "这里还没有内容" : "没有找到匹配的收藏")
                .font(.headline)
            Text(searchText.isEmpty ? "点击右下角「+」贴一个网页链接，我来帮你提炼成好看的卡片。" : "试试换个关键词或切换筛选类型。")
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
                .padding(.horizontal, 32)
            if searchText.isEmpty {
                Button {
                    showAddSheet = true
                } label: {
                    Label("添加第一个网站", systemImage: "plus")
                        .font(.subheadline.weight(.semibold))
                        .padding(.horizontal, 18)
                        .padding(.vertical, 10)
                }
                .buttonStyle(.borderedProminent)
                .clipShape(Capsule())
            }
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 52)
    }

    private func toggleRead(_ item: WebItem) {
        Haptics.success()
        withAnimation(.spring(response: 0.3, dampingFraction: 0.8)) {
            item.isRead.toggle()
        }
        try? modelContext.save()
    }

    private func toggleFavorite(_ item: WebItem) {
        Haptics.light()
        withAnimation(.spring(response: 0.3, dampingFraction: 0.8)) {
            item.isFavorite.toggle()
        }
        try? modelContext.save()
    }

    private func archiveItem(_ item: WebItem) {
        Haptics.medium()
        withAnimation(.spring(response: 0.3, dampingFraction: 0.8)) {
            item.isArchived = true
        }
        try? modelContext.save()
    }

    private func deleteItem(_ item: WebItem) {
        Haptics.warning()
        withAnimation {
            modelContext.delete(item)
        }
        try? modelContext.save()
    }
}
