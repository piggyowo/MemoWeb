import SwiftUI
import SwiftData

struct SettingsView: View {
    @Environment(\.modelContext) private var modelContext
    @Query private var items: [WebItem]

    @AppStorage("theme_color") private var themeColorRaw = AppThemeColor.ocean.rawValue
    @AppStorage("appearance_mode") private var appearanceRaw = AppearanceMode.system.rawValue

    @AppStorage("ai_base_url") private var aiBaseURL = "https://api.openai.com/v1"
    @AppStorage("ai_api_key") private var aiAPIKey = ""
    @AppStorage("ai_model") private var aiModel = "gpt-4o-mini"

    @State private var isTestingAI = false
    @State private var testStatusMessage: String?
    @State private var showExportSheet = false
    @State private var exportedJSON = ""

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    Picker("外观模式", selection: $appearanceRaw) {
                        ForEach(AppearanceMode.allCases) { mode in
                            Text(mode.label).tag(mode.rawValue)
                        }
                    }
                    .pickerStyle(.segmented)

                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 14) {
                            ForEach(AppThemeColor.allCases) { theme in
                                Button {
                                    Haptics.light()
                                    themeColorRaw = theme.rawValue
                                } label: {
                                    VStack(spacing: 6) {
                                        Circle()
                                            .fill(theme.color)
                                            .frame(width: 34, height: 34)
                                            .overlay {
                                                if themeColorRaw == theme.rawValue {
                                                    Image(systemName: "checkmark")
                                                        .font(.caption.weight(.bold))
                                                        .foregroundStyle(.white)
                                                }
                                            }
                                        Text(theme.label)
                                            .font(.caption2)
                                            .foregroundStyle(.secondary)
                                    }
                                }
                                .buttonStyle(.plain)
                            }
                        }
                        .padding(.vertical, 6)
                    }
                } header: {
                    Text("颜值与外观")
                }

                Section {
                    TextField("Base URL", text: $aiBaseURL)
                        .keyboardType(.URL)
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled()

                    SecureField("API Key（留空则使用本地智能规则）", text: $aiAPIKey)
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled()

                    TextField("模型名称（如 gpt-4o-mini / deepseek-chat）", text: $aiModel)
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled()

                    Button {
                        Task { await testAIConnection() }
                    } label: {
                        HStack {
                            if isTestingAI {
                                ProgressView()
                                    .controlSize(.small)
                            } else {
                                Image(systemName: "antenna.radiowaves.left.and.right")
                            }
                            Text(isTestingAI ? "测试中…" : "测试 AI 连接")
                        }
                    }
                    .disabled(isTestingAI || aiAPIKey.trimmingCharacters(in: .whitespaces).isEmpty)

                    if let testStatusMessage {
                        Text(testStatusMessage)
                            .font(.caption)
                            .foregroundStyle(testStatusMessage.contains("成功") ? .green : .orange)
                    }
                } header: {
                    Text("AI 摘要引擎（OpenAI 兼容）")
                } footer: {
                    Text("支持 OpenAI、DeepSeek、Gemini OpenAI 兼容端点、硅基流动等。Key 仅保存在你的设备本地。")
                }

                Section {
                    Button {
                        prepareExport()
                    } label: {
                        Label("导出 JSON 备份", systemImage: "square.and.arrow.up")
                    }

                    Button {
                        SampleData.insertSamples(into: modelContext)
                        Haptics.success()
                    } label: {
                        Label("导入示例卡片", systemImage: "sparkles.rectangle.stack")
                    }

                    Button(role: .destructive) {
                        clearArchived()
                    } label: {
                        Label("清空已归档（\(items.filter { $0.isArchived }.count)）", systemImage: "trash")
                    }
                } header: {
                    Text("数据管理")
                }

                Section {
                    HStack {
                        Text("当前收藏")
                        Spacer()
                        Text("\(items.count) 条")
                            .foregroundStyle(.secondary)
                    }
                    HStack {
                        Text("版本")
                        Spacer()
                        Text("1.0.0 (SwiftUI)")
                            .foregroundStyle(.secondary)
                    }
                } header: {
                    Text("关于 MemoWeb")
                } footer: {
                    Text("把每一个曾经打动你的网页，变成随时愿意重新翻开的卡片。")
                }
            }
            .navigationTitle("设置")
            .sheet(isPresented: $showExportSheet) {
                NavigationStack {
                    ScrollView {
                        Text(exportedJSON)
                            .font(.system(.caption, design: .monospaced))
                            .textSelection(.enabled)
                            .padding()
                    }
                    .navigationTitle("JSON 备份")
                    .navigationBarTitleDisplayMode(.inline)
                    .toolbar {
                        ToolbarItem(placement: .cancellationAction) {
                            Button("关闭") { showExportSheet = false }
                        }
                        ToolbarItem(placement: .confirmationAction) {
                            ShareLink(item: exportedJSON) {
                                Label("分享", systemImage: "square.and.arrow.up")
                            }
                        }
                    }
                }
            }
        }
    }

    private func testAIConnection() async {
        isTestingAI = true
        testStatusMessage = nil
        defer { isTestingAI = false }
        let config = AIConfig(baseURL: aiBaseURL, apiKey: aiAPIKey, model: aiModel)
        do {
            testStatusMessage = try await AIService.shared.testConnection(config: config)
            Haptics.success()
        } catch {
            testStatusMessage = "连接失败：\(error.localizedDescription)"
            Haptics.warning()
        }
    }

    private func prepareExport() {
        let dtos = items.map { WebItemExportDTO(from: $0) }
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        encoder.dateEncodingStrategy = .iso8601
        if let data = try? encoder.encode(dtos), let string = String(data: data, encoding: .utf8) {
            exportedJSON = string
            showExportSheet = true
        }
    }

    private func clearArchived() {
        Haptics.warning()
        for item in items where item.isArchived {
            modelContext.delete(item)
        }
        try? modelContext.save()
    }
}
