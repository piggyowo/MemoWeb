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
        let d = UserDefaults.standard
        return AIConfig(
            baseURL: d.string(forKey: "ai_base_url") ?? "https://api.openai.com/v1",
            apiKey: d.string(forKey: "ai_api_key") ?? "",
            model: d.string(forKey: "ai_model") ?? "gpt-4o-mini"
        )
    }
}

actor AIService {
    static let shared = AIService()

    func summarize(metadata: PageMetadata, config: AIConfig = AIConfig.load()) async -> AISummaryResult {
        if config.isConfigured, let remote = try? await callOpenAICompatible(metadata: metadata, config: config) {
            return remote
        }
        return fallbackSummarize(metadata: metadata)
    }

    func testConnection(config: AIConfig) async throws -> String {
        guard let endpoint = chatEndpoint(from: config.baseURL) else { throw URLError(.badURL) }
        var request = URLRequest(url: endpoint)
        request.httpMethod = "POST"
        request.timeoutInterval = 15
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.setValue("Bearer \(config.apiKey.trimmingCharacters(in: .whitespacesAndNewlines))", forHTTPHeaderField: "Authorization")

        let payload: [String: Any] = [
            "model": config.model.trimmingCharacters(in: .whitespacesAndNewlines),
            "messages": [["role": "user", "content": "Reply OK only."]],
            "max_tokens": 8
        ]
        request.httpBody = try JSONSerialization.data(withJSONObject: payload)

        let (data, response) = try await URLSession.shared.data(for: request)
        guard let http = response as? HTTPURLResponse else { throw URLError(.badServerResponse) }
        guard (200...299).contains(http.statusCode) else {
            let body = String(data: data, encoding: .utf8) ?? ""
            throw NSError(domain: "AIService", code: http.statusCode, userInfo: [
                NSLocalizedDescriptionKey: "HTTP \(http.statusCode)：\(body.prefix(100))"
            ])
        }
        return "连接成功！"
    }

    private func callOpenAICompatible(metadata: PageMetadata, config: AIConfig) async throws -> AISummaryResult {
        guard let endpoint = chatEndpoint(from: config.baseURL) else { throw URLError(.badURL) }
        let prompt = """
        你是一个精致的个人网页知识库编辑。请用简洁自然的中文提炼以下网页。
        严格只返回 JSON 对象（不要 Markdown 代码块）：
        {
          "title": "精炼标题",
          "type": "article | tool | video | design | repo",
          "oneLineSummary": "一句话核心价值（20-45字）",
          "keyPoints": ["要点1", "要点2", "要点3"],
          "tags": ["标签1", "标签2", "标签3"],
          "readingMinutes": 3
        }

        链接：\(metadata.normalizedURL)
        域名：\(metadata.domain)
        标题：\(metadata.title)
        描述：\(metadata.description)
        正文：\(String(metadata.bodyExcerpt.prefix(2000)))
        """

        let payload: [String: Any] = [
            "model": config.model.trimmingCharacters(in: .whitespacesAndNewlines),
            "messages": [
                ["role": "system", "content": "只输出合法 JSON。"],
                ["role": "user", "content": prompt]
            ],
            "temperature": 0.35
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
        let cleaned = stripCodeFences(rawContent)
        guard let contentData = cleaned.data(using: .utf8) else { throw URLError(.cannotParseResponse) }
        return try JSONDecoder().decode(AISummaryResult.self, from: contentData)
    }

    private func chatEndpoint(from baseURL: String) -> URL? {
        var trimmed = baseURL.trimmingCharacters(in: .whitespacesAndNewlines)
        while trimmed.hasSuffix("/") { trimmed.removeLast() }
        if trimmed.hasSuffix("/chat/completions") { return URL(string: trimmed) }
        if trimmed.hasSuffix("/v1") { return URL(string: "\(trimmed)/chat/completions") }
        return URL(string: "\(trimmed)/v1/chat/completions")
    }

    private func stripCodeFences(_ text: String) -> String {
        var out = text.trimmingCharacters(in: .whitespacesAndNewlines)
        if out.hasPrefix("```") {
            if let nl = out.firstIndex(of: "\n") { out = String(out[out.index(after: nl)...]) }
            if out.hasSuffix("```") { out = String(out.dropLast(3)) }
        }
        return out.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    func fallbackSummarize(metadata: PageMetadata) -> AISummaryResult {
        let baseSummary: String
        if !metadata.description.isEmpty {
            baseSummary = String(metadata.description.prefix(96))
        } else if !metadata.bodyExcerpt.isEmpty {
            baseSummary = String(metadata.bodyExcerpt.prefix(96)) + "…"
        } else {
            baseSummary = "来自 \(metadata.domain) 的\(metadata.guessedType.label)收藏，打开即可继续阅读。"
        }

        var points: [String] = []
        let source = metadata.bodyExcerpt.isEmpty ? metadata.description : metadata.bodyExcerpt
        let sentences = source
            .components(separatedBy: CharacterSet(charactersIn: "。！？!?;\n"))
            .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
            .filter { $0.count >= 16 && $0.count <= 92 }

        for sentence in sentences {
            if points.count >= 3 { break }
            if !points.contains(sentence) { points.append(sentence) }
        }

        if points.isEmpty {
            points = [
                "来源站点：\(metadata.domain)",
                "自动归类为「\(metadata.guessedType.label)」",
                "填写 AI API Key 后可开启深度要点总结"
            ]
        }

        var tags: [String] = [metadata.guessedType.label]
        if let first = metadata.domain.split(separator: ".").first, first.count >= 2 && first.count <= 16 {
            tags.append(String(first).capitalized)
        }
        let map: [(String, String)] = [
            ("swift", "Swift"), ("ios", "iOS"), ("android", "Android"),
            ("ai", "AI"), ("design", "设计"), ("ui", "UI/UX"),
            ("github", "开源"), ("python", "Python"), ("react", "前端"),
            ("工具", "效率工具"), ("教程", "教程")
        ]
        let lower = "\(metadata.title) \(metadata.description) \(metadata.domain)".lowercased()
        for (k, v) in map where lower.contains(k) && !tags.contains(v) && tags.count < 4 {
            tags.append(v)
        }

        let minutes = metadata.guessedType == .tool ? 1 : max(1, min(15, metadata.cleanReadableText.count / 350))
        return AISummaryResult(
            title: metadata.title,
            type: metadata.guessedType.rawValue,
            oneLineSummary: baseSummary,
            keyPoints: points,
            tags: tags,
            readingMinutes: minutes
        )
    }
}
