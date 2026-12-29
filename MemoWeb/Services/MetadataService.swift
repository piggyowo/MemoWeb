import Foundation

struct PageMetadata {
    var normalizedURL: String
    var domain: String
    var title: String
    var description: String
    var imageURL: String?
    var faviconURL: String?
    var siteName: String?
    var bodyExcerpt: String
    var cleanReadableText: String
    var guessedType: WebItemType
}

enum MetadataError: LocalizedError {
    case invalidURL

    var errorDescription: String? {
        switch self {
        case .invalidURL: return "请输入有效的网页链接（例如 https://example.com）"
        }
    }
}

enum URLNormalizer {
    private static let trackingParams: Set<String> = [
        "utm_source", "utm_medium", "utm_campaign", "utm_term", "utm_content",
        "spm", "spm_id_from", "from", "vd_source", "fbclid", "gclid",
        "igshid", "share_source", "share_medium", "ref"
    ]

    static func normalize(_ rawInput: String) -> URL? {
        let trimmed = rawInput.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return nil }

        let withScheme = (trimmed.lowercased().hasPrefix("http://") || trimmed.lowercased().hasPrefix("https://"))
            ? trimmed
            : "https://\(trimmed)"

        guard var components = URLComponents(string: withScheme), components.host != nil else {
            return nil
        }

        if let queryItems = components.queryItems, !queryItems.isEmpty {
            let filtered = queryItems.filter { !trackingParams.contains($0.name.lowercased()) }
            components.queryItems = filtered.isEmpty ? nil : filtered
        }
        components.fragment = nil
        return components.url
    }
}

actor MetadataService {
    static let shared = MetadataService()

    func fetchMetadata(for rawInput: String) async throws -> PageMetadata {
        guard let url = URLNormalizer.normalize(rawInput), let host = url.host?.lowercased() else {
            throw MetadataError.invalidURL
        }

        let cleanDomain = host.hasPrefix("www.") ? String(host.dropFirst(4)) : host
        let guessedType = detectType(url: url, domain: cleanDomain, title: "", description: "")
        let fallbackFavicon = "https://www.google.com/s2/favicons?domain=\(cleanDomain)&sz=128"

        var request = URLRequest(url: url)
        request.timeoutInterval = 12
        request.setValue(
            "Mozilla/5.0 (iPhone; CPU iPhone OS 18_0 like Mac OS X) AppleWebKit/605.1.15 (KHTML, like Gecko) Version/18.0 Mobile/15E148 Safari/604.1",
            forHTTPHeaderField: "User-Agent"
        )
        request.setValue("text/html,application/xhtml+xml;q=0.9,*/*;q=0.8", forHTTPHeaderField: "Accept")
        request.setValue("zh-CN,zh;q=0.9,en;q=0.8", forHTTPHeaderField: "Accept-Language")

        do {
            let (data, response) = try await URLSession.shared.data(for: request)
            if let http = response as? HTTPURLResponse, !(200...399).contains(http.statusCode) {
                return skeleton(url: url, domain: cleanDomain, favicon: fallbackFavicon, type: guessedType, note: "未能自动读取网页正文（HTTP \(http.statusCode)），你可以手动补充。")
            }

            let html = decodeHTML(data: data, response: response)
            let ogTitle = extractMeta(html: html, attribute: "property", name: "og:title")
                ?? extractMeta(html: html, attribute: "name", name: "twitter:title")
            let pageTitle = extractTitle(html: html)
            let finalTitle = cleanInline(ogTitle ?? pageTitle ?? cleanDomain)

            let ogDesc = extractMeta(html: html, attribute: "property", name: "og:description")
                ?? extractMeta(html: html, attribute: "name", name: "description")
                ?? extractMeta(html: html, attribute: "name", name: "twitter:description")
            let finalDesc = cleanInline(ogDesc ?? "")

            let ogImageRaw = extractMeta(html: html, attribute: "property", name: "og:image")
                ?? extractMeta(html: html, attribute: "name", name: "twitter:image")
            let finalImage = resolveURL(raw: ogImageRaw, relativeTo: url)

            let siteName = cleanInline(extractMeta(html: html, attribute: "property", name: "og:site_name") ?? cleanDomain)
            let readable = extractReadableParagraphs(html: html)
            let refinedType = detectType(url: url, domain: cleanDomain, title: finalTitle, description: finalDesc)

            return PageMetadata(
                normalizedURL: url.absoluteString,
                domain: cleanDomain,
                title: finalTitle.isEmpty ? cleanDomain : finalTitle,
                description: finalDesc,
                imageURL: finalImage,
                faviconURL: fallbackFavicon,
                siteName: siteName,
                bodyExcerpt: String(readable.prefix(2600)),
                cleanReadableText: String(readable.prefix(12000)),
                guessedType: refinedType
            )
        } catch {
            return skeleton(url: url, domain: cleanDomain, favicon: fallbackFavicon, type: guessedType, note: "暂时无法直接访问该网页，已保留规范化链接。")
        }
    }

    private func skeleton(url: URL, domain: String, favicon: String, type: WebItemType, note: String) -> PageMetadata {
        let fallbackTitle = (url.lastPathComponent.isEmpty || url.lastPathComponent == "/") ? domain : url.lastPathComponent
        return PageMetadata(
            normalizedURL: url.absoluteString,
            domain: domain,
            title: fallbackTitle,
            description: note,
            imageURL: nil,
            faviconURL: favicon,
            siteName: domain,
            bodyExcerpt: "",
            cleanReadableText: "",
            guessedType: type
        )
    }

    private func decodeHTML(data: Data, response: URLResponse) -> String {
        if let utf8 = String(data: data, encoding: .utf8) { return utf8 }
        if let encodingName = response.textEncodingName {
            let cfEncoding = CFStringConvertIANACharSetNameToEncoding(encodingName as CFString)
            if cfEncoding != kCFStringEncodingInvalidId {
                let nsEncoding = CFStringConvertEncodingToNSStringEncoding(cfEncoding)
                if let str = String(data: data, encoding: String.Encoding(rawValue: nsEncoding)) {
                    return str
                }
            }
        }
        return String(decoding: data, as: UTF8.self)
    }

    private func extractTitle(html: String) -> String? {
        guard let regex = try? NSRegularExpression(pattern: "<title[^>]*>(.*?)</title>", options: [.caseInsensitive, .dotMatchesLineSeparators]) else {
            return nil
        }
        let range = NSRange(html.startIndex..., in: html)
        guard let match = regex.firstMatch(in: html, range: range),
              let titleRange = Range(match.range(at: 1), in: html) else {
            return nil
        }
        return String(html[titleRange])
    }

    private func extractMeta(html: String, attribute: String, name: String) -> String? {
        let escapedName = NSRegularExpression.escapedPattern(for: name)
        let patterns = [
            "<meta[^>]*\(attribute)=[\"']\(escapedName)[\"'][^>]*content=[\"']([^\"']*)[\"'][^>]*>",
            "<meta[^>]*content=[\"']([^\"']*)[\"'][^>]*\(attribute)=[\"']\(escapedName)[\"'][^>]*>"
        ]
        for pattern in patterns {
            guard let regex = try? NSRegularExpression(pattern: pattern, options: [.caseInsensitive, .dotMatchesLineSeparators]) else { continue }
            let range = NSRange(html.startIndex..., in: html)
            if let match = regex.firstMatch(in: html, range: range),
               let contentRange = Range(match.range(at: 1), in: html) {
                let val = String(html[contentRange]).trimmingCharacters(in: .whitespacesAndNewlines)
                if !val.isEmpty { return val }
            }
        }
        return nil
    }

    private func extractReadableParagraphs(html: String) -> String {
        var cleaned = html
        let stripBlocks = [
            "<script[^>]*>.*?</script>",
            "<style[^>]*>.*?</style>",
            "<noscript[^>]*>.*?</noscript>",
            "<nav[^>]*>.*?</nav>",
            "<footer[^>]*>.*?</footer>",
            "<!--.*?-->",
            "<svg[^>]*>.*?</svg>"
        ]
        for pattern in stripBlocks {
            if let regex = try? NSRegularExpression(pattern: pattern, options: [.caseInsensitive, .dotMatchesLineSeparators]) {
                cleaned = regex.stringByReplacingMatches(in: cleaned, range: NSRange(cleaned.startIndex..., in: cleaned), withTemplate: " ")
            }
        }

        // Convert block tags to paragraph breaks for clean reader view
        let breakTags = "</p>|</div>|</li>|</h1>|</h2>|</h3>|</h4>|<br\\s*/?>"
        if let regex = try? NSRegularExpression(pattern: breakTags, options: [.caseInsensitive]) {
            cleaned = regex.stringByReplacingMatches(in: cleaned, range: NSRange(cleaned.startIndex..., in: cleaned), withTemplate: "\n\n")
        }
        if let tagRegex = try? NSRegularExpression(pattern: "<[^>]+>", options: [.dotMatchesLineSeparators]) {
            cleaned = tagRegex.stringByReplacingMatches(in: cleaned, range: NSRange(cleaned.startIndex..., in: cleaned), withTemplate: " ")
        }

        let lines = decodeEntities(cleaned)
            .components(separatedBy: .newlines)
            .map {
                $0.components(separatedBy: .whitespaces)
                    .filter { !$0.isEmpty }
                    .joined(separator: " ")
                    .trimmingCharacters(in: .whitespaces)
            }
            .filter { $0.count >= 24 }

        // Deduplicate repetitive nav-like lines
        var seen = Set<String>()
        var paragraphs: [String] = []
        for line in lines {
            if seen.insert(line).inserted {
                paragraphs.append(line)
            }
        }
        return paragraphs.joined(separator: "\n\n")
    }

    private func cleanInline(_ input: String) -> String {
        decodeEntities(input)
            .components(separatedBy: .whitespacesAndNewlines)
            .filter { !$0.isEmpty }
            .joined(separator: " ")
            .trimmingCharacters(in: .whitespacesAndNewlines)
    }

    private func decodeEntities(_ input: String) -> String {
        var text = input
        let entities: [String: String] = [
            "&amp;": "&", "&lt;": "<", "&gt;": ">",
            "&quot;": "\"", "&#39;": "'", "&apos;": "'",
            "&nbsp;": " ", "&mdash;": "—", "&ndash;": "–", "&hellip;": "…"
        ]
        for (k, v) in entities {
            text = text.replacingOccurrences(of: k, with: v)
        }
        return text
    }

    private func resolveURL(raw: String?, relativeTo base: URL) -> String? {
        guard let raw = raw?.trimmingCharacters(in: .whitespacesAndNewlines), !raw.isEmpty else { return nil }
        if raw.hasPrefix("//") { return "https:\(raw)" }
        if let resolved = URL(string: raw, relativeTo: base)?.absoluteURL,
           resolved.scheme == "http" || resolved.scheme == "https" {
            return resolved.absoluteString
        }
        return nil
    }

    private func detectType(url: URL, domain: String, title: String, description: String) -> WebItemType {
        let combined = "\(domain) \(url.path.lowercased()) \(title.lowercased()) \(description.lowercased())"
        if domain.contains("github.com") || domain.contains("gitlab.com") || domain.contains("gitee.com") || domain.contains("huggingface.co") {
            return .repo
        }
        if domain.contains("bilibili.com") || domain.contains("b23.tv") || domain.contains("youtube.com") || domain.contains("youtu.be") || domain.contains("vimeo.com") || domain.contains("douyin.com") {
            return .video
        }
        if domain.contains("dribbble.com") || domain.contains("behance.net") || domain.contains("figma.com") || domain.contains("pinterest.com") || domain.contains("unsplash.com") || domain.contains("mobbin.com") || domain.contains("zcool.com.cn") || domain.contains("huaban.com") || domain.contains("awwwards.com") {
            return .design
        }
        let toolHints = ["tool", "app.", "convert", "generator", "calculator", "editor", "excalidraw", "notion.so", "linear.app", "canva", "remove.bg", "regex", "json", "在线工具", "生成器", "转换器", "效率工具", "工作台", "白板"]
        if toolHints.contains(where: { combined.contains($0) }) {
            return .tool
        }
        return .article
    }
}
