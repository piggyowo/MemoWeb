import SwiftUI
import SwiftData

struct SettingsView: View {
    @Environment(\.modelContext) private var modelContext
    @EnvironmentObject private var toastCenter: ToastCenter
    @Query private var items: [WebItem]

    @AppStorage("theme_color") private var themeColorRaw = AppThemeColor.ocean.rawValue
    @AppStorage("appearance_mode") private var appearanceRaw = AppearanceMode.system.rawValue

    @AppStorage("ai_base_url") private var aiBaseURL = "https://api.openai.com/v1"
    @AppStorage("ai_api_key") private var aiAPIKey = ""
    @AppStorage("ai_model") private var aiModel = "gpt-4o-mini"

    @State private var isTestingAI = false
    @State private var testStatusMessage: String?
    @State private var showExportSheet = false
    @State private var showImportSheet = false
    @State private var exportedJSON = ""
    @State private var importJSONText = ""

    private var currentTheme: AppThemeColor {
        AppThemeColor(rawValue: themeColorRaw) ?? .ocean
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 20) {
                    Text("设置")
                        .font(.system(size: 32, weight: .bold, design: .rounded))
                        .padding(.top, 8)

                    appearanceCard
                    aiEngineCard
                    backupCard
                    aboutCard

                    Spacer(minLength: MemoTokens.Space.tabBarBottomInset)
                }
                .padding(.horizontal, MemoTokens.Space.md)
            }
            .background(Color.clear)
            .navigationBarTitleDisplayMode(.inline)
            .sheet(isPresented: $showExportSheet) {
                NavigationStack {
                    ScrollView {
                        Text(exportedJSON)
                            .font(.system(.caption, design: .monospaced))
                            .textSelection(.enabled)
                            .padding()
                    }
                    .navigationTitle("导出 JSON 备份")
                    .navigationBarTitleDisplayMode(.inline)
                    .toolbar {
                        ToolbarItem(placement: .cancellationAction) { Button("关闭") { showExportSheet = false } }
                        ToolbarItem(placement: .confirmationAction) {
                            ShareLink(item: exportedJSON) { Label("分享", systemImage: "square.and.arrow.up") }
                        }
                    }
                }
            }
            .sheet(isPresented: $showImportSheet) {
                NavigationStack {
                    VStack(alignment: .leading, spacing: 12) {
                        Text("粘贴 MemoWeb 导出的 JSON 备份内容，会自动跳过重复链接。")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                        TextEditor(text: $importJSONText)
                            .font(.system(.caption, design: .monospaced))
                            .padding(10)
                            .background(RoundedRectangle(cornerRadius: 14).fill(Color.primary.opacity(0.05)))
                    }
                    .padding()
                    .navigationTitle("导入 JSON 备份")
                    .navigationBarTitleDisplayMode(.inline)
                    .toolbar {
                        ToolbarItem(placement: .cancellationAction) { Button("取消") { showImportSheet = false } }
                        ToolbarItem(placement: .confirmationAction) {
                            Button("开始导入") {
                                runImport()
                            }
                            .fontWeight(.bold)
                            .disabled(importJSONText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                        }
                    }
                }
            }
        }
    }

    private var appearanceCard: some View {
        VStack(alignment: .leading, spacing: 14) {
            Label("外观与主题", systemImage: "paintpalette.fill")
                .font(.headline.weight(.bold))
                .foregroundStyle(currentTheme.primary)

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
                            Haptics.soft()
                            withAnimation(MemoTokens.Motion.smooth) {
                                themeColorRaw = theme.rawValue
                            }
                        } label: {
                            VStack(spacing: 7) {
                                Circle()
                                    .fill(theme.gradient)
                                    .frame(width: 40, height: 40)
                                    .overlay {
                                        if themeColorRaw == theme.rawValue {
                                            Image(systemName: "checkmark")
                                                .font(.caption.weight(.bold))
                                                .foregroundStyle(.white)
                                        }
                                    }
                                    .shadow(color: theme.primary.opacity(themeColorRaw == theme.rawValue ? 0.45 : 0.12), radius: 8, x: 0, y: 4)
                                Text(theme.label)
                                    .font(.caption2.weight(.medium))
                                    .foregroundStyle(themeColorRaw == theme.rawValue ? .primary : .secondary)
                            }
                        }
                        .buttonStyle(ScalePressButtonStyle(scale: 0.90))
                    }
                }
                .padding(.vertical, 4)
            }
        }
        .padding(18)
        .glassCard()
    }

    private var aiEngineCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            Label("AI 摘要引擎", systemImage: "sparkles")
                .font(.headline.weight(.bold))
                .foregroundStyle(currentTheme.primary)

            TextField("Base URL", text: $aiBaseURL)
                .keyboardType(.URL)
                .textInputAutocapitalization(.never)
                .autocorrectionDisabled()
                .padding(12)
                .background(RoundedRectangle(cornerRadius: 12).fill(Color.primary.opacity(0.055)))

            SecureField("API Key（留空使用本地智能规则）", text: $aiAPIKey)
                .textInputAutocapitalization(.never)
                .autocorrectionDisabled()
                .padding(12)
                .background(RoundedRectangle(cornerRadius: 12).fill(Color.primary.opacity(0.055)))

            TextField("模型名（gpt-4o-mini / deepseek-chat）", text: $aiModel)
                .textInputAutocapitalization(.never)
                .autocorrectionDisabled()
                .padding(12)
                .background(RoundedRectangle(cornerRadius: 12).fill(Color.primary.opacity(0.055)))

            Button {
                Task { await testAI() }
            } label: {
                HStack {
                    if isTestingAI { ProgressView().controlSize(.small) }
                    else { Image(systemName: "antenna.radiowaves.left.and.right") }
                    Text(isTestingAI ? "测试连接中…" : "测试 AI 连接")
                        .fontWeight(.semibold)
                }
                .foregroundStyle(currentTheme.primary)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 11)
                .background(RoundedRectangle(cornerRadius: 13).fill(currentTheme.primary.opacity(0.12)))
            }
            .buttonStyle(ScalePressButtonStyle())
            .disabled(isTestingAI || aiAPIKey.trimmingCharacters(in: .whitespaces).isEmpty)

            if let testStatusMessage {
                Text(testStatusMessage)
                    .font(.caption)
                    .foregroundStyle(testStatusMessage.contains("成功") ? .green : .orange)
            }
        }
        .padding(18)
        .glassCard()
    }

    private var backupCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            Label("数据备份与维护", systemImage: "externaldrive.fill")
                .font(.headline.weight(.bold))
                .foregroundStyle(currentTheme.primary)

            HStack(spacing: 10) {
                Button {
                    if let json = BackupService.exportJSON(items: items) {
                        exportedJSON = json
                        showExportSheet = true
                    }
                } label: {
                    Label("导出 JSON", systemImage: "square.and.arrow.up")
                        .font(.subheadline.weight(.semibold))
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 11)
                        .background(RoundedRectangle(cornerRadius: 13).fill(Color.primary.opacity(0.06)))
                }
                .buttonStyle(ScalePressButtonStyle())

                Button {
                    importJSONText = ""
                    showImportSheet = true
                } label: {
                    Label("导入 JSON", systemImage: "square.and.arrow.down")
                        .font(.subheadline.weight(.semibold))
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 11)
                        .background(RoundedRectangle(cornerRadius: 13).fill(Color.primary.opacity(0.06)))
                }
                .buttonStyle(ScalePressButtonStyle())
            }

            Button {
                SampleData.insertSamples(into: modelContext)
                Haptics.success()
                toastCenter.show("已补充示例卡片", icon: "sparkles.rectangle.stack")
            } label: {
                Label("补充示例卡片（自动去重）", systemImage: "sparkles.rectangle.stack")
                    .font(.subheadline.weight(.medium))
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.vertical, 6)
            }

            let archivedCount = items.filter { $0.isArchived }.count
            Button(role: .destructive) {
                clearArchived()
            } label: {
                Label("清空已归档（\(archivedCount)）", systemImage: "trash")
                    .font(.subheadline.weight(.medium))
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.vertical, 4)
            }
            .disabled(archivedCount == 0)
        }
        .padding(18)
        .glassCard()
    }

    private var aboutCard: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text("MemoWeb")
                    .font(.headline.weight(.bold))
                Spacer()
                Text("v2.0.0")
                    .font(.caption.weight(.bold))
                    .foregroundStyle(currentTheme.primary)
                    .padding(.horizontal, 9)
                    .padding(.vertical, 4)
                    .background(Capsule().fill(currentTheme.primary.opacity(0.14)))
            }
            Text("当前共收藏 \(items.count) 张卡片 · 数据全部保存在本机 SwiftData")
                .font(.caption)
                .foregroundStyle(.secondary)
            Text("把每一个曾经打动你的网页，变成随时愿意重新翻开的卡片。")
                .font(.caption)
                .foregroundStyle(.tertiary)
        }
        .padding(18)
        .glassCard()
    }

    private func testAI() async {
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

    private func runImport() {
        do {
            let count = try BackupService.importJSON(importJSONText, into: modelContext, existing: items)
            showImportSheet = false
            Haptics.success()
            toastCenter.show("成功导入 \(count) 条新卡片", icon: "checkmark.circle.fill")
        } catch {
            Haptics.warning()
            toastCenter.show("导入失败：JSON 格式不正确", icon: "exclamationmark.triangle.fill")
        }
    }

    private func clearArchived() {
        Haptics.warning()
        for item in items where item.isArchived {
            modelContext.delete(item)
        }
        try? modelContext.save()
        toastCenter.show("已清空归档卡片", icon: "trash.fill")
    }
}
