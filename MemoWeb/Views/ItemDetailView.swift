import SwiftUI
import SwiftData
import SafariServices
import UIKit

struct ItemDetailView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var modelContext
    @Environment(\.openURL) private var openURL

    @Bindable var item: WebItem
    @State private var showSafari = false
    @State private var isResummarizing = false
    @State private var copiedToast = false

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    heroHeader
                    summaryCard
                    if !item.keyPoints.isEmpty {
                        keyPointsCard
                    }
                    notesCard
                    actionBar
                }
                .padding(16)
                .padding(.bottom, 24)
            }
            .background(Color(.systemGroupedBackground))
            .navigationTitle("卡片详情")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button {
                        Haptics.light()
                        item.isFavorite.toggle()
                        try? modelContext.save()
                    } label: {
                        Image(systemName: item.isFavorite ? "heart.fill" : "heart")
                            .foregroundStyle(item.isFavorite ? .pink : .primary)
                    }
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button("完成") {
                        try? modelContext.save()
                        dismiss()
                    }
                    .fontWeight(.semibold)
                }
            }
            .sheet(isPresented: $showSafari) {
                if let url = item.url {
                    SafariWebView(url: url)
                        .ignoresSafeArea()
                }
            }
            .overlay(alignment: .top) {
                if copiedToast {
                    Text("已复制链接")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(.white)
                        .padding(.horizontal, 14)
                        .padding(.vertical, 8)
                        .background(Capsule().fill(Color.black.opacity(0.78)))
                        .padding(.top, 12)
                        .transition(.move(edge: .top).combined(with: .opacity))
                }
            }
        }
    }

    private var heroHeader: some View {
        VStack(alignment: .leading, spacing: 12) {
            if let imageURL = item.imageURLString, let url = URL(string: imageURL) {
                AsyncImage(url: url) { phase in
                    if case .success(let image) = phase {
                        image
                            .resizable()
                            .scaledToFill()
                            .frame(height: 190)
                            .frame(maxWidth: .infinity)
                            .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
                    }
                }
            }

            HStack(spacing: 10) {
                FaviconBadge(urlString: item.faviconURLString, fallbackType: item.itemType, size: 32)
                VStack(alignment: .leading, spacing: 2) {
                    Text(item.domain)
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(.primary)
                    Text("收藏于 \(item.formattedDate) · 约 \(item.readingMinutes) 分钟")
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                }
                Spacer()
                TypeBadge(type: item.itemType)
            }

            Text(item.title)
                .font(.title3.weight(.bold))
                .foregroundStyle(.primary)
                .textSelection(.enabled)

            if !item.tags.isEmpty {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 8) {
                        ForEach(item.tags, id: \.self) { tag in
                            Text("#\(tag)")
                                .font(.caption.weight(.medium))
                                .foregroundStyle(item.itemType.tintColor)
                                .padding(.horizontal, 10)
                                .padding(.vertical, 5)
                                .background(Capsule().fill(item.itemType.tintColor.opacity(0.12)))
                        }
                    }
                }
            }
        }
        .padding(16)
        .memoCard()
    }

    private var summaryCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Label("一句话核心", systemImage: "sparkles")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(item.itemType.tintColor)
                Spacer()
                Button {
                    Task { await resummarize() }
                } label: {
                    if isResummarizing {
                        ProgressView()
                            .controlSize(.small)
                    } else {
                        Label("重新总结", systemImage: "arrow.clockwise")
                            .font(.caption.weight(.semibold))
                    }
                }
                .disabled(isResummarizing)
            }

            Text(item.oneLineSummary)
                .font(.body)
                .lineSpacing(4)
                .foregroundStyle(.primary)
                .textSelection(.enabled)
        }
        .padding(16)
        .memoCard()
    }

    private var keyPointsCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            Label("核心要点", systemImage: "list.bullet.rectangle.portrait")
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(.secondary)

            ForEach(Array(item.keyPoints.enumerated()), id: \.offset) { idx, point in
                HStack(alignment: .top, spacing: 10) {
                    Text("\(idx + 1)")
                        .font(.caption.weight(.bold))
                        .foregroundStyle(.white)
                        .frame(width: 22, height: 22)
                        .background(Circle().fill(item.itemType.tintColor))
                    Text(point)
                        .font(.subheadline)
                        .lineSpacing(3)
                        .foregroundStyle(.primary)
                }
            }
        }
        .padding(16)
        .memoCard()
    }

    private var notesCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            Label("我的随手笔记", systemImage: "pencil.line")
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(.secondary)

            TextEditor(text: $item.personalNote)
                .frame(minHeight: 88)
                .scrollContentBackground(.hidden)
                .padding(10)
                .background(RoundedRectangle(cornerRadius: 12).fill(Color(.tertiarySystemFill)))
        }
        .padding(16)
        .memoCard()
    }

    private var actionBar: some View {
        VStack(spacing: 10) {
            Button {
                Haptics.light()
                showSafari = true
            } label: {
                Label("沉浸打开原网页", systemImage: "safari.fill")
                    .font(.headline)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 13)
            }
            .buttonStyle(.borderedProminent)
            .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))

            HStack(spacing: 10) {
                Button {
                    Haptics.success()
                    item.isRead.toggle()
                    try? modelContext.save()
                } label: {
                    Label(item.isRead ? "标为未读" : "标为已读", systemImage: item.isRead ? "circle" : "checkmark.circle.fill")
                        .font(.subheadline.weight(.semibold))
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 11)
                }
                .buttonStyle(.bordered)
                .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))

                Button {
                    UIPasteboard.general.string = item.urlString
                    Haptics.light()
                    withAnimation { copiedToast = true }
                    Task {
                        try? await Task.sleep(for: .seconds(1.6))
                        withAnimation { copiedToast = false }
                    }
                } label: {
                    Label("复制链接", systemImage: "doc.on.doc")
                        .font(.subheadline.weight(.semibold))
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 11)
                }
                .buttonStyle(.bordered)
                .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))

                if let url = item.url {
                    ShareLink(item: url) {
                        Image(systemName: "square.and.arrow.up")
                            .font(.subheadline.weight(.semibold))
                            .frame(width: 46, height: 42)
                    }
                    .buttonStyle(.bordered)
                    .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                }
            }

            if let url = item.url {
                Button {
                    openURL(url)
                } label: {
                    Text("在系统浏览器中打开")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .padding(.top, 2)
                }
            }
        }
    }

    private func resummarize() async {
        isResummarizing = true
        defer { isResummarizing = false }
        if let meta = try? await MetadataService.shared.fetchMetadata(for: item.urlString) {
            let result = await AIService.shared.summarize(metadata: meta)
            item.oneLineSummary = result.oneLineSummary
            item.keyPoints = result.keyPoints
            if !result.tags.isEmpty { item.tags = result.tags }
            if let minutes = result.readingMinutes { item.readingMinutes = minutes }
            try? modelContext.save()
            Haptics.success()
        }
    }
}

struct SafariWebView: UIViewControllerRepresentable {
    let url: URL

    func makeUIViewController(context: Context) -> SFSafariViewController {
        let controller = SFSafariViewController(url: url)
        controller.preferredControlTintColor = .systemBlue
        controller.dismissButtonStyle = .close
        return controller
    }

    func updateUIViewController(_ uiViewController: SFSafariViewController, context: Context) {}
}
