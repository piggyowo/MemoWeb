import SwiftUI
import SwiftData

enum CollectionFilter: Identifiable, Hashable {
    case unread
    case favorites
    case archived
    case type(WebItemType)
    case tag(String)

    var id: String {
        switch self {
        case .unread: return "unread"
        case .favorites: return "favorites"
        case .archived: return "archived"
        case .type(let t): return "type-\(t.rawValue)"
        case .tag(let name): return "tag-\(name)"
        }
    }

    var title: String {
        switch self {
        case .unread: return "未读清单"
        case .favorites: return "我的收藏"
        case .archived: return "已归档"
        case .type(let t): return "\(t.label)合集"
        case .tag(let name): return "#\(name)"
        }
    }
}

struct CollectionsView: View {
    @Query(sort: \WebItem.createdAt, order: .reverse) private var items: [WebItem]
    let theme: AppThemeColor
    @State private var activeFilter: CollectionFilter?

    private var allTags: [(tag: String, count: Int)] {
        var counts: [String: Int] = [:]
        for item in items where !item.isArchived {
            for tag in item.tags { counts[tag, default: 0] += 1 }
        }
        return counts.map { ($0.key, $0.value) }.sorted { $0.count > $1.count }
    }

    private let columns = [GridItem(.flexible(), spacing: 12), GridItem(.flexible(), spacing: 12)]

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 22) {
                    Text("合集")
                        .font(.system(size: 32, weight: .bold, design: .rounded))
                        .padding(.top, 8)

                    HStack(spacing: 12) {
                        statusTile(title: "未读", count: items.filter { !$0.isRead && !$0.isArchived }.count, icon: "tray.full.fill", color: theme.primary) {
                            activeFilter = .unread
                        }
                        statusTile(title: "收藏", count: items.filter { $0.isFavorite && !$0.isArchived }.count, icon: "heart.fill", color: .pink) {
                            activeFilter = .favorites
                        }
                        statusTile(title: "归档", count: items.filter { $0.isArchived }.count, icon: "archivebox.fill", color: .secondary) {
                            activeFilter = .archived
                        }
                    }

                    VStack(alignment: .leading, spacing: 12) {
                        Text("按内容类型")
                            .font(.headline.weight(.bold))

                        LazyVGrid(columns: columns, spacing: 12) {
                            ForEach(WebItemType.allCases) { type in
                                let count = items.filter { !$0.isArchived && $0.itemType == type }.count
                                Button {
                                    Haptics.soft()
                                    activeFilter = .type(type)
                                } label: {
                                    VStack(alignment: .leading, spacing: 10) {
                                        HStack {
                                            Image(systemName: type.systemImage)
                                                .font(.title3)
                                                .foregroundStyle(type.tintColor)
                                                .frame(width: 40, height: 40)
                                                .background(RoundedRectangle(cornerRadius: 13).fill(type.tintColor.opacity(0.14)))
                                            Spacer()
                                            Text("\(count)")
                                                .font(.title2.weight(.bold))
                                                .foregroundStyle(.primary)
                                        }
                                        Text(type.label)
                                            .font(.headline.weight(.bold))
                                            .foregroundStyle(.primary)
                                        Text(type.subtitlePlaceholder)
                                            .font(.caption)
                                            .foregroundStyle(.secondary)
                                    }
                                    .padding(16)
                                    .frame(maxWidth: .infinity, alignment: .leading)
                                    .glassCard(cornerRadius: 22)
                                }
                                .buttonStyle(ScalePressButtonStyle(scale: 0.96))
                            }
                        }
                    }

                    if !allTags.isEmpty {
                        VStack(alignment: .leading, spacing: 12) {
                            Text("智能标签云")
                                .font(.headline.weight(.bold))

                            LazyVGrid(columns: [GridItem(.adaptive(minimum: 98), spacing: 8)], spacing: 8) {
                                ForEach(allTags, id: \.tag) { entry in
                                    Button {
                                        Haptics.soft()
                                        activeFilter = .tag(entry.tag)
                                    } label: {
                                        HStack(spacing: 4) {
                                            Text("#\(entry.tag)").lineLimit(1)
                                            Text("\(entry.count)").foregroundStyle(.secondary)
                                        }
                                        .font(.caption.weight(.semibold))
                                        .padding(.horizontal, 12)
                                        .padding(.vertical, 9)
                                        .frame(maxWidth: .infinity)
                                        .glassCard(cornerRadius: MemoTokens.Radius.pill, opacity: 0.65)
                                    }
                                    .buttonStyle(ScalePressButtonStyle(scale: 0.95))
                                }
                            }
                        }
                    }

                    Spacer(minLength: MemoTokens.Space.tabBarBottomInset)
                }
                .padding(.horizontal, MemoTokens.Space.md)
            }
            .background(Color.clear)
            .navigationBarTitleDisplayMode(.inline)
            .navigationDestination(item: $activeFilter) { filter in
                FilteredListView(filter: filter, allItems: items, theme: theme)
            }
        }
    }

    private func statusTile(title: String, count: Int, icon: String, color: Color, action: @escaping () -> Void) -> some View {
        Button {
            Haptics.soft()
            action()
        } label: {
            VStack(alignment: .leading, spacing: 8) {
                HStack {
                    Image(systemName: icon).foregroundStyle(color)
                    Spacer()
                    Text("\(count)").font(.title2.weight(.bold)).foregroundStyle(.primary)
                }
                Text(title).font(.subheadline.weight(.semibold)).foregroundStyle(.secondary)
            }
            .padding(14)
            .frame(maxWidth: .infinity, alignment: .leading)
            .glassCard(cornerRadius: 20)
        }
        .buttonStyle(ScalePressButtonStyle(scale: 0.95))
    }
}

struct FilteredListView: View {
    let filter: CollectionFilter
    let allItems: [WebItem]
    let theme: AppThemeColor
    @State private var selectedItem: WebItem?

    private var matched: [WebItem] {
        allItems.filter { item in
            switch filter {
            case .unread: return !item.isRead && !item.isArchived
            case .favorites: return item.isFavorite && !item.isArchived
            case .archived: return item.isArchived
            case .type(let t): return !item.isArchived && item.itemType == t
            case .tag(let name): return !item.isArchived && item.tags.contains(name)
            }
        }
    }

    var body: some View {
        ZStack {
            AmbientBackground(theme: theme)
            ScrollView {
                if matched.isEmpty {
                    ContentUnavailableView("暂无内容", systemImage: "tray", description: Text("这个分类下还没有收藏。"))
                        .padding(.top, 80)
                } else {
                    LazyVStack(spacing: 14) {
                        ForEach(matched) { item in
                            Button {
                                Haptics.light()
                                selectedItem = item
                            } label: {
                                AdaptiveWebCard(item: item)
                            }
                            .buttonStyle(ScalePressButtonStyle(scale: 0.985))
                        }
                    }
                    .padding(MemoTokens.Space.md)
                    .padding(.bottom, MemoTokens.Space.tabBarBottomInset)
                }
            }
        }
        .navigationTitle(filter.title)
        .sheet(item: $selectedItem) { item in
            ItemDetailView(item: item, theme: theme)
        }
    }
}
