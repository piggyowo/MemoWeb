import SwiftUI
import SwiftData
import UIKit

struct AddLinkSheet: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var modelContext

    @State private var urlInput = ""
    @State private var isAnalyzing = false
    @State private var errorMessage: String?

    @State private var parsedMetadata: PageMetadata?
    @State private var editableTitle = ""
    @State private var editableSummary = ""
    @State private var editableKeyPoints: [String] = []
    @State private var editableTagsText = ""
    @State private var selectedType: WebItemType = .article
    @State private var readingMinutes = 3

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    inputCard

                    if let errorMessage {
                        Label(errorMessage, systemImage: "exclamationmark.triangle.fill")
                            .font(.subheadline)
                            .foregroundStyle(.orange)
                            .padding(.horizontal, 4)
                    }

                    if isAnalyzing {
                        VStack(spacing: 12) {
                            ProgressView()
                                .controlSize(.large)
                            Text("正在抓取网页并生成摘要卡片…")
                                .font(.subheadline)
                                .foregroundStyle(.secondary)
                        }
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 36)
                        .memoCard()
                    } else if parsedMetadata != nil {
                        previewEditor
                    }
                }
                .padding(16)
            }
            .background(Color(.systemGroupedBackground))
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
                    .fontWeight(.semibold)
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
            Text("粘贴网页链接")
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(.secondary)

            HStack(spacing: 10) {
                TextField("https://example.com/article", text: $urlInput)
                    .keyboardType(.URL)
                    .textInputAutocapitalization(.never)
                    .autocorrectionDisabled()
                    .submitLabel(.go)
                    .onSubmit {
                        Task { await analyzeURL() }
                    }
                    .padding(12)
                    .background(
                        RoundedRectangle(cornerRadius: 14, style: .continuous)
                            .fill(Color(.tertiarySystemFill))
                    )

                Button {
                    if let pasted = UIPasteboard.general.string {
                        urlInput = pasted.trimmingCharacters(in: .whitespacesAndNewlines)
                        Haptics.light()
                    }
                } label: {
                    Image(systemName: "doc.on.clipboard")
                        .font(.body.weight(.medium))
                        .frame(width: 44, height: 44)
                        .background(
                            RoundedRectangle(cornerRadius: 14, style: .continuous)
                                .fill(Color(.tertiarySystemFill))
                        )
                }
                .accessibilityLabel("粘贴剪贴板")
            }

            Button {
                Haptics.light()
                Task { await analyzeURL() }
            } label: {
                HStack {
                    Image(systemName: "sparkles")
                    Text(isAnalyzing ? "正在解析…" : "智能抓取并生成卡片")
                        .fontWeight(.semibold)
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 12)
            }
            .buttonStyle(.borderedProminent)
            .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
            .disabled(urlInput.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty || isAnalyzing)
        }
        .padding(16)
        .memoCard()
    }

    private var previewEditor: some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack {
                Label("卡片预览与微调", systemImage: "slider.horizontal.3")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(.secondary)
                Spacer()
                Text(AIConfig.load().isConfigured ? "AI 已总结" : "智能规则生成")
                    .font(.caption2.weight(.semibold))
                    .foregroundStyle(AIConfig.load().isConfigured ? .green : .secondary)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 4)
                    .background(Capsule().fill(Color.primary.opacity(0.06)))
            }

            VStack(alignment: .leading, spacing: 8) {
                Text("类型")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(.secondary)
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 8) {
                        ForEach(WebItemType.allCases) { type in
                            Button {
                                Haptics.light()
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
                                .background(
                                    Capsule()
                                        .fill(selectedType == type ? type.tintColor : type.tintColor.opacity(0.12))
                                )
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }
            }

            VStack(alignment: .leading, spacing: 6) {
                Text("标题")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(.secondary)
                TextField("标题", text: $editableTitle, axis: .vertical)
                    .lineLimit(1...3)
                    .padding(11)
                    .background(RoundedRectangle(cornerRadius: 12).fill(Color(.tertiarySystemFill)))
            }

            VStack(alignment: .leading, spacing: 6) {
                Text("一句话总结")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(.secondary)
                TextField("一句话说明这个网站有什么用", text: $editableSummary, axis: .vertical)
                    .lineLimit(2...5)
                    .padding(11)
                    .background(RoundedRectangle(cornerRadius: 12).fill(Color(.tertiarySystemFill)))
            }

            VStack(alignment: .leading, spacing: 6) {
                Text("标签（用逗号分隔）")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(.secondary)
                TextField("iOS, 效率工具, 灵感", text: $editableTagsText)
                    .padding(11)
                    .background(RoundedRectangle(cornerRadius: 12).fill(Color(.tertiarySystemFill)))
            }

            if !editableKeyPoints.isEmpty {
                VStack(alignment: .leading, spacing: 8) {
                    Text("提炼要点")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(.secondary)
                    ForEach(Array(editableKeyPoints.enumerated()), id: \.offset) { idx, point in
                        HStack(alignment: .top, spacing: 8) {
                            Text("\(idx + 1)")
                                .font(.caption2.weight(.bold))
                                .foregroundStyle(.white)
                                .frame(width: 18, height: 18)
                                .background(Circle().fill(selectedType.tintColor))
                            Text(point)
                                .font(.subheadline)
                                .foregroundStyle(.primary)
                        }
                    }
                }
            }
        }
        .padding(16)
        .memoCard()
    }

    private func autoDetectClipboard() {
        guard urlInput.isEmpty,
              let text = UIPasteboard.general.string?.trimmingCharacters(in: .whitespacesAndNewlines),
              text.lowercased().hasPrefix("http://") || text.lowercased().hasPrefix("https://") else {
            return
        }
        urlInput = text
    }

    private func analyzeURL() async {
        errorMessage = nil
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
            readingMinutes: readingMinutes
        )

        modelContext.insert(newItem)
        try? modelContext.save()
        Haptics.success()
        dismiss()
    }
}
