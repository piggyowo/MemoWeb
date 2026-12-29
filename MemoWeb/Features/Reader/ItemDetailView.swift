import SwiftUI
import SwiftData
import SafariServices
import UIKit

enum ReaderMode: String, CaseIterable, Identifiable {
    case summary = "卡片摘要"
    case reader = "纯净正文"

    var id: String { rawValue }
}

struct ItemDetailView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var modelContext
    @Environment(\.openURL) private var openURL
    @EnvironmentObject private var toastCenter: ToastCenter

    @Bindable var item: WebItem
    let theme: AppThemeColor

    @State private var mode: ReaderMode = .summary
    @State private var showSafari = false
    @State private var isResummarizing = false

    var body: some View {
        NavigationStack {
            ZStack {
                AmbientBackground(theme: theme)

                ScrollView {
                    VStack(alignment: .leading, spacing: 18) {
                        heroCard

                        Picker("阅读模式", selection: $mode) {
                            ForEach(ReaderMode.allCases) { m in
                                Text(m.rawValue).tag(m)
                            }
                        }
                        .pickerStyle(.segmented)

                        if mode == .summary {
                            summaryCard
                            if !item.keyPoints.isEmpty { keyPointsCard }
                            notesCard
                        } else {
                            readerBodyCard
                        }

                        actionBar
                    }
                    .padding(MemoTokens.Space.md)
                    .padding(.bottom, 26)
                }
            }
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
                    .fontWeight(.bold)
                }
            }
            .sheet(isPresented: $showSafari) {
                if let url = item.url {
                    SafariWebView(url: url).ignoresSafeArea()
                }
            }
        }
    }

    private var heroCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            if let img = item.imageURLString, let url = URL(string: img) {
                AsyncImage(url: url) { phase in
                    if case .success(let image) = phase {
                        image
                            .resizable()
                            .scaledToFill()
                            .frame(height: 196)
                            .frame(maxWidth: .infinity)
                            .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
                    }
                }
            }

            HStack(spacing: 10) {
                FaviconBadge(urlString: item.faviconURLString, fallbackType: item.itemType, size: 34)
                VStack(alignment: .leading, spacing: 2) {
                    Text(item.domain)
                        .font(.caption.weight(.semibold))
                    Text("收藏于 \(item.formattedDate) · 约 \(item.readingMinutes) 分钟")
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                }
                Spacer()
                TypeBadge(type: item.itemType)
            }

            Text(item.title)
                .font(.title3.weight(.bold))
                .textSelection(.enabled)

            if !item.tags.isEmpty {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 6) {
                        ForEach(item.tags, id: \.self) { tag in
                            TagPill(title: tag, tint: item.itemType.tintColor)
                        }
                    }
                }
            }
        }
        .padding(18)
        .glassCard()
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
                        ProgressView().controlSize(.small)
                    } else {
                        Label("重新总结", systemImage: "arrow.clockwise")
                            .font(.caption.weight(.semibold))
                    }
                }
                .disabled(isResummarizing)
            }

            Text(item.oneLineSummary)
                .font(.body)
                .lineSpacing(5)
                .textSelection(.enabled)
        }
        .padding(18)
        .glassCard()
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
                        .lineSpacing(4)
                }
            }
        }
        .padding(18)
        .glassCard()
    }

    private var readerBodyCard: some View {
        VStack(alignment: .leading, spacing: 14) {
            if item.cleanBodyText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                VStack(spacing: 12) {
                    Image(systemName: "doc.plaintext")
                        .font(.system(size: 30))
                        .foregroundStyle(.tertiary)
                    Text("暂时没有缓存的纯净正文")
                        .font(.subheadline.weight(.semibold))
                    Text("可以点右上角「重新总结」尝试重新提取，或直接用内置 Safari 打开原网页。")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .multilineTextAlignment(.center)
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 28)
            } else {
                let paragraphs = item.cleanBodyText
                    .components(separatedBy: "\n\n")
                    .filter { !$0.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty }
                ForEach(Array(paragraphs.enumerated()), id: \.offset) { _, para in
                    Text(para)
                        .font(.system(size: 16))
                        .lineSpacing(6.5)
                        .textSelection(.enabled)
                }
            }
        }
        .padding(20)
        .glassCard()
    }

    private var notesCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            Label("随手笔记", systemImage: "pencil.line")
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(.secondary)

            TextEditor(text: $item.personalNote)
                .frame(minHeight: 88)
                .scrollContentBackground(.hidden)
                .padding(10)
                .background(RoundedRectangle(cornerRadius: 13).fill(Color.primary.opacity(0.055)))
        }
        .padding(18)
        .glassCard()
    }

    private var actionBar: some View {
        VStack(spacing: 10) {
            Button {
                Haptics.light()
                showSafari = true
            } label: {
                Label("沉浸打开原网页", systemImage: "safari.fill")
                    .font(.headline)
                    .foregroundStyle(.white)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 14)
                    .background(RoundedRectangle(cornerRadius: 16, style: .continuous).fill(theme.gradient))
            }
            .buttonStyle(ScalePressButtonStyle())

            HStack(spacing: 10) {
                Button {
                    Haptics.success()
                    item.isRead.toggle()
                    try? modelContext.save()
                    toastCenter.show(item.isRead ? "已标记已读" : "已标回未读", icon: "checkmark.circle.fill")
                } label: {
                    Label(item.isRead ? "标为未读" : "标为已读", systemImage: item.isRead ? "circle" : "checkmark.circle.fill")
                        .font(.subheadline.weight(.semibold))
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 12)
                }
                .glassCard(cornerRadius: 14, opacity: 0.65)
                .buttonStyle(ScalePressButtonStyle(scale: 0.96))

                Button {
                    UIPasteboard.general.string = item.urlString
                    Haptics.light()
                    toastCenter.show("已复制网页链接", icon: "doc.on.doc.fill", duration: 1.8)
                } label: {
                    Label("复制链接", systemImage: "doc.on.doc")
                        .font(.subheadline.weight(.semibold))
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 12)
                }
                .glassCard(cornerRadius: 14, opacity: 0.65)
                .buttonStyle(ScalePressButtonStyle(scale: 0.96))

                if let url = item.url {
                    ShareLink(item: url) {
                        Image(systemName: "square.and.arrow.up")
                            .font(.subheadline.weight(.semibold))
                            .frame(width: 48, height: 44)
                    }
                    .glassCard(cornerRadius: 14, opacity: 0.65)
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
            if let m = result.readingMinutes { item.readingMinutes = m }
            if !meta.cleanReadableText.isEmpty { item.cleanBodyText = meta.cleanReadableText }
            try? modelContext.save()
            Haptics.success()
            toastCenter.show("已重新生成摘要与正文", icon: "sparkles")
        }
    }
}

struct SafariWebView: UIViewControllerRepresentable {
    let url: URL
    func makeUIViewController(context: Context) -> SFSafariViewController {
        let controller = SFSafariViewController(url: url)
        controller.dismissButtonStyle = .close
        return controller
    }
    func updateUIViewController(_ uiViewController: SFSafariViewController, context: Context) {}
}
