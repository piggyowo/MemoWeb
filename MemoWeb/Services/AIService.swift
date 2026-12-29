import Foundation

struct AISummaryResult: Codable {
    var title: String?
    var type: String?
    var oneLineSummary: String
    var keyPoints: [String]
    var tags: [String]
    var readingMinutes: Int?
}

struct AIConfig {
    var baseURL: String
    var apiKey: String
    var model: String

    var isConfigured: Bool {
        !baseURL.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty &&
        !apiKey.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty &&
        !model.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    static func load() -> AIConfig {
        let defaults = UserDefaults.standard
        return AIConfig(
            baseURL: defaults.string(forKey: "ai_base_url") ?? "https://api.openai.com/v1",
            apiKey: defaults.string(forKey: "ai_api_key") ?? "",
            model: defaults.string(forKey: "ai_model") ?? "gpt-4o-mini"
        )
    }
}

actor AIService {
    static let shared = AIService()

    func summarize(metadata: PageMetadata, config: AIConfig = AIConfig.load()) async -> AISummaryResult {
        if config.isConfigured {
            if let remote = try? await callOpenAICompatible(metadata: metadata, config: config) {
                return remote
            }
        }
        return fallbackSummarize(metadata: metadata)
    }

    func testConnection(config: AIConfig) async throws -> String {
        guard let endpoint = chatEndpoint(from: config.baseURL) else {
            throw URLError(.badURL)
        }
        var request = URLRequest(url: endpoint)
        request.httpMethod = "POST"
        request.timeoutInterval = 15
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.setValue("Bearer \(config.apiKey.trimmingCharacters(in: .whitespacesAndNewlines))", forHTTPHeaderField: "Authorization")

        let payload: [String: Any] = [
            "model": config.model.trimmingCharacters(in: .whitespacesAndNewlines),
            "messages": [
                ["role": "user", "content": "Reply with OK only."]
            ],
            "max_tokens": 10
        ]
        request.httpBody = try JSONSerialization.data(withJSONObject: payload)

        let (data, response) = try await URLSession.shared.data(for: request)
        guard let http = response as? HTTPURLResponse else {
            throw URLError(.badServerResponse)
        }
        guard (200...299).contains(http.statusCode) else {
            let body = String(data: data, encoding: .utf8) ?? ""
            throw NSError(domain: "AIService", code: http.statusCode, userInfo: [
                NSLocalizedDescriptionKey: "接口返回 HTTP \(http.statusCode)：\(body.prefix(120))"
            ])
        }
        return "连接成功！"
    }

    private func callOpenAICompatible(metadata: PageMetadata, config: AIConfig) async throws -> AISummaryResult {
        guard let endpoint = chatEndpoint(from: config.baseURL) else {
            throw URLError(.badURL)
        }

        let prompt = """
        你是一个个人网页知识库助手。请根据以下网页信息，用简洁、自然、像杂志编辑一样的中文总结。
        只返回严格的 JSON 对象，不要包含 Markdown 代码块或多余解释：
        {
          "title": "精炼标题（可沿用原标题）",
          "type": "article | tool | video | design | repo",
          "oneLineSummary": "一句话核心价值（20-45字）",
          "keyPoints": ["要点1", "要点2", "要点3"],
          "tags": ["标签1", "标签2", "标签3"],
          "readingMinutes": 3
        }

        网页链接：\(metadata.normalizedURL)
        域名：\(metadata.domain)
        标题：\(metadata.title)
        描述：\(metadata.description)
        正文节选：\(String(metadata.bodyExcerpt.prefix(2000)))
        """

        let payload: [String: Any] = [
            "model": config.model.trimmingCharacters(in: .whitespacesAndNewlines),
            "messages": [
                ["role": "system", "content": "你只输出合法 JSON，不输出任何多余文字。"],
                ["role": "user", "content": prompt]
            ],
            "temperature": 0.4
        ]

        var request = URLRequest(url: endpoint)
        request.httpMethod = "POST"
        request.timeoutInterval = 25
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.setValue("Bearer \(config.apiKey.trimmingCharacters(in: .whitespacesAndNewlines))", forHTTPHeaderField: "Authorization")
        request.httpBody = try JSONSerialization.data(withJSONObject: payload)

        let (data, response) = try await URLSession.shared.data(for: request)
        guard let http = response as? HTTPURLResponse, (200...299).contains(http.statusCode) else {
            throw URLError(.badServerResponse)
        }

        guard let json = try JSONSerialization.jsonObject(with: data) as? [String: Any],
              let choices = json["choices"] as? [[String: Any]],
              let message = choices.first?["message"] as? [String: Any],
              let rawContent = message["content"] as? String else {
            throw URLError(.cannotParseResponse)
        }

        let cleanedJSON = stripCodeFences(rawContent)
        guard let contentData = cleanedJSON.data(using: .utf8) else {
            throw URLError(.cannotParseResponse)
        }
        return try JSONDecoder().decode(AISummaryResult.self, from: contentData)
    }

    private func chatEndpoint(from baseURL: String) -> URL? {
        var trimmed = baseURL.trimmingCharacters(in: .whitespacesAndNewlines)
        while trimmed.hasSuffix("/") { trimmed.removeLast() }
        if trimmed.hasSuffix("/chat/completions") {
            return URL(string: trimmed)
        }
        if trimmed.hasSuffix("/v1") {
            return URL(string: "\(trimmed)/chat/completions")
        }
        return URL(string: "\(trimmed)/v1/chat/completions")
    }

    private func stripCodeFences(_ text: String) -> String {
        var output = text.trimmingCharacters(in: .whitespacesAndNewlines)
        if output.hasPrefix("```") {
            if let firstNewline = output.firstIndex(of: "\n") {
                output = String(output[output.index(after: firstNewline)...])
            }
            if output.hasSuffix("```") {
                output = String(output.dropLast(3))
            }
        }
        return output.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    func fallbackSummarize(metadata: PageMetadata) -> AISummaryResult {
        let baseSummary: String
        if !metadata.description.isEmpty {
            baseSummary = String(metadata.description.prefix(90))
        } else if !metadata.bodyExcerpt.isEmpty {
            baseSummary = String(metadata.bodyExcerpt.prefix(90)) + "…"
        } else {
            baseSummary = "来自 \(metadata.domain) 的\(metadata.guessedType.label)收藏，打开可查看完整内容。"
        }

        var points: [String] = []
        let sourceText = metadata.bodyExcerpt.isEmpty ? metadata.description : metadata.bodyExcerpt
        let sentences = sourceText
            .components(separatedBy: CharacterSet(charactersIn: "。！？!?;\n"))
            .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
            .filter { $0.count >= 16 && $0.count <= 90 }

        for sentence in sentences {
            if points.count >= 3 { break }
            if !points.contains(sentence) {
                points.append(sentence)
            }
        }

        if points.isEmpty {
            points = [
                "来源站点：\(metadata.domain)",
                "自动识别为「\(metadata.guessedType.label)」类型卡片",
                "在设置中填写 AI API Key 后可开启深度总结"
            ]
        }

        var tags: [String] = [metadata.guessedType.label]
        let domainParts = metadata.domain.split(separator: ".")
        if let first = domainParts.first, first.count >= 2 && first.count <= 16 {
            tags.append(String(first).capitalized)
        }
        let keywordMap: [(String, String)] = [
            ("swift", "Swift"),
            ("ios", "iOS"),
            ("android", "Android"),
            ("ai", "AI"),
            ("llm", "AI"),
            ("design", "设计"),
            ("ui", "UI/UX"),
            ("react", "前端"),
            ("python", "Python"),
            ("开源", "开源"),
            ("教程", "教程"),
            ("工具", "效率工具")
        ]
        let lowerCombined = "\(metadata.title) \(metadata.description) \(metadata.domain)".lowercased()
        for (keyword, tag) in keywordMap where lowerCombined.contains(keyword) {
            if !tags.contains(tag) && tags.count < 4 {
                tags.append(tag)
            }
        }

        let estimatedMinutes = max(1, min(15, metadata.bodyExcerpt.count / 350))

        return AISummaryResult(
            title: metadata.title,
            type: metadata.guessedType.rawValue,
            oneLineSummary: baseSummary,
            keyPoints: points,
            tags: tags,
            readingMinutes: metadata.guessedType == .tool ? 1 : estimatedMinutes
        )
    }
}
