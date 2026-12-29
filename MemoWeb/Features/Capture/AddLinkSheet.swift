import SwiftUI
import SwiftData
import UIKit

struct AddLinkSheet: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var modelContext
    @EnvironmentObject private var toastCenter: ToastCenter
    @Query private var existingItems: [WebItem]

    let theme: AppThemeColor

    @State private var urlInput = ""
    @State private var isAnalyzing = false
    @State private var errorMessage: String?
    @State private var duplicateItem: WebItem?

    @State private var parsedMetadata: PageMetadata?
    @State private var editableTitle = ""
    @State private var editableSummary = ""
    @State private var editableKeyPoints: [String] = []
    @State private var editableTagsText = ""
    @State private var selectedType: WebItemType = .article
    @State private var readingMinutes = 3

    var body: some View {
        NavigationStack {
            ZStack {
                AmbientBackground(theme: theme)

                ScrollView {
                    VStack(alignment: .leading, spacing: 18) {
                        inputCard

                        if let duplicateItem {
                            HStack(spacing: 10) {
                                Image(systemName: "info.circle.fill")
                                    .foregroundStyle(.orange)
                                Text("链接已在库中：\(duplicateItem.title)")
                                    .font(.caption.weight(.medium))
                                    .lineLimit(1)
                            }
                            .padding(12)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .glassCard(cornerRadius: 16)
                        }

                        if let errorMessage {
                            Label(errorMessage, systemImage: "exclamationmark.triangle.fill")
                                .font(.subheadline)
                                .foregroundStyle(.orange)
                                .padding(.horizontal, 4)
                        }

                        if isAnalyzing {
                            ShimmerSkeletonCard()
                        } else if parsedMetadata != nil {
                            previewEditor
                        }
                    }
                    .padding(MemoTokens.Space.md)
                }
            }
            .navigationTitle("收藏新网站")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("取消") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("保存") {
                        saveItem()
                    }
                    .fontWeight(.bold)
                    .disabled(parsedMetadata == nil || editableTitle.trimmingCharacters(in: .whitespaces).isEmpty)
                }
            }
            .onAppear {
                autoDetectClipboard()
            }
        }
    }

    private var inputCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("粘贴网页链接（自动去除追踪参数）")
                .font(.caption.weight(.semibold))
                .foregroundStyle(.secondary)

            HStack(spacing: 10) {
                TextField("https://example.com/article", text: $urlInput)
                    .keyboardType(.URL)
                    .textInputAutocapitalization(.never)
                    .autocorrectionDisabled()
                    .submitLabel(.go)
                    .onSubmit { Task { await analyzeURL() } }
                    .padding(13)
                    .background(RoundedRectangle(cornerRadius: 15, style: .continuous).fill(Color.primary.opacity(0.06)))

                Button {
                    if let pasted = UIPasteboard.general.string {
                        urlInput = pasted.trimmingCharacters(in: .whitespacesAndNewlines)
                        Haptics.light()
                        checkDuplicate()
                    }
                } label: {
                    Image(systemName: "doc.on.clipboard")
                        .font(.body.weight(.semibold))
                        .foregroundStyle(theme.primary)
                        .frame(width: 46, height: 46)
                        .background(RoundedRectangle(cornerRadius: 15, style: .continuous).fill(theme.primary.opacity(0.12)))
                }
                .buttonStyle(ScalePressButtonStyle(scale: 0.92))
            }

            Button {
                Haptics.medium()
                Task { await analyzeURL() }
            } label: {
                HStack(spacing: 6) {
                    Image(systemName: "sparkles")
                    Text(isAnalyzing ? "正在解析与提炼…" : "智能抓取并生成卡片")
                        .fontWeight(.bold)
                }
                .foregroundStyle(.white)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 13)
                .background(RoundedRectangle(cornerRadius: 16, style: .continuous).fill(theme.gradient))
            }
            .buttonStyle(ScalePressButtonStyle())
            .disabled(urlInput.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty || isAnalyzing)
        }
        .padding(18)
        .glassCard()
    }

    private var previewEditor: some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack {
                Label("卡片预览与微调", systemImage: "slider.horizontal.3")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(.secondary)
                Spacer()
                Text(AIConfig.load().isConfigured ? "AI 已提炼" : "智能规则生成")
                    .font(.caption2.weight(.bold))
                    .foregroundStyle(AIConfig.load().isConfigured ? .green : theme.primary)
                    .padding(.horizontal, 9)
                    .padding(.vertical, 4)
                    .background(Capsule().fill((AIConfig.load().isConfigured ? Color.green : theme.primary).opacity(0.12)))
            }

            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    ForEach(WebItemType.allCases) { type in
                        Button {
                            Haptics.soft()
                            selectedType = type
                        } label: {
                            HStack(spacing: 5) {
                                Image(systemName: type.systemImage)
                                Text(type.label)
                            }
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(selectedType == type ? .white : type.tintColor)
                            .padding(.horizontal, 12)
                            .padding(.vertical, 7)
                            .background(Capsule().fill(selectedType == type ? type.tintColor : type.tintColor.opacity(0.12)))
                        }
                        .buttonStyle(.plain)
                    }
                }
            }

            fieldBlock(title: "标题") {
                TextField("标题", text: $editableTitle, axis: .vertical)
                    .lineLimit(1...3)
            }

            fieldBlock(title: "一句话总结") {
                TextField("这个网站值得再回来看的理由", text: $editableSummary, axis: .vertical)
                    .lineLimit(2...5)
            }

            fieldBlock(title: "标签（逗号分隔）") {
                TextField("iOS, 工具, 灵感", text: $editableTagsText)
            }

            if !editableKeyPoints.isEmpty {
                VStack(alignment: .leading, spacing: 9) {
                    Text("核心要点")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(.secondary)
                    ForEach(Array(editableKeyPoints.enumerated()), id: \.offset) { idx, point in
                        HStack(alignment: .top, spacing: 9) {
                            Text("\(idx + 1)")
                                .font(.caption2.weight(.bold))
                                .foregroundStyle(.white)
                                .frame(width: 20, height: 20)
                                .background(Circle().fill(selectedType.tintColor))
                            Text(point)
                                .font(.subheadline)
                                .foregroundStyle(.primary)
                        }
                    }
                }
            }
        }
        .padding(18)
        .glassCard()
    }

    private func fieldBlock<Content: View>(title: String, @ViewBuilder content: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(title)
                .font(.caption.weight(.semibold))
                .foregroundStyle(.secondary)
            content()
                .padding(12)
                .background(RoundedRectangle(cornerRadius: 13, style: .continuous).fill(Color.primary.opacity(0.055)))
        }
    }

    private func autoDetectClipboard() {
        guard urlInput.isEmpty,
              let text = UIPasteboard.general.string?.trimmingCharacters(in: .whitespacesAndNewlines),
              text.lowercased().hasPrefix("http://") || text.lowercased().hasPrefix("https://") else { return }
        urlInput = text
        checkDuplicate()
    }

    private func checkDuplicate() {
        guard let normalized = URLNormalizer.normalize(urlInput)?.absoluteString else {
            duplicateItem = nil
            return
        }
        duplicateItem = existingItems.first { $0.urlString == normalized }
    }

    private func analyzeURL() async {
        errorMessage = nil
        checkDuplicate()
        isAnalyzing = true
        defer { isAnalyzing = false }

        do {
            let meta = try await MetadataService.shared.fetchMetadata(for: urlInput)
            let summary = await AIService.shared.summarize(metadata: meta)
            parsedMetadata = meta
            editableTitle = (summary.title?.isEmpty == false ? summary.title! : meta.title)
            editableSummary = summary.oneLineSummary
            editableKeyPoints = summary.keyPoints
            editableTagsText = summary.tags.joined(separator: ", ")
            selectedType = WebItemType(rawValue: summary.type ?? "") ?? meta.guessedType
            readingMinutes = summary.readingMinutes ?? 3
            Haptics.success()
        } catch {
            errorMessage = error.localizedDescription
            Haptics.warning()
        }
    }

    private func saveItem() {
        guard let meta = parsedMetadata else { return }
        let tags = editableTagsText
            .components(separatedBy: CharacterSet(charactersIn: ",，、"))
            .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
            .filter { !$0.isEmpty }

        let newItem = WebItem(
            urlString: meta.normalizedURL,
            domain: meta.domain,
            title: editableTitle.trimmingCharacters(in: .whitespacesAndNewlines),
            oneLineSummary: editableSummary.trimmingCharacters(in: .whitespacesAndNewlines),
            keyPoints: editableKeyPoints,
            tags: tags,
            type: selectedType,
            imageURLString: meta.imageURL,
            faviconURLString: meta.faviconURL,
            readingMinutes: readingMinutes,
            cleanBodyText: meta.cleanReadableText
        )

        modelContext.insert(newItem)
        try? modelContext.save()
        Haptics.success()
        toastCenter.show("已保存「\(newItem.title)」", icon: "checkmark.circle.fill")
        dismiss()
    }
}
