import Foundation
import SwiftUI

struct PageMetadata {
    var normalizedURL: String
    var domain: String
    var title: String
    var description: String
    var imageURL: String?
    var faviconURL: String?
    var siteName: String?
    var bodyExcerpt: String
    var guessedType: WebItemType
}

enum MetadataError: LocalizedError {
    case invalidURL
    case networkFailed(String)

    var errorDescription: String? {
        switch self {
        case .invalidURL: return "请输入有效的网页链接（例如 https://example.com）"
        case .networkFailed(let msg): return "抓取失败：\(msg)"
        }
    }
}

actor MetadataService {
    static let shared = MetadataService()

    func fetchMetadata(for rawInput: String) async throws -> PageMetadata {
        let trimmed = rawInput.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { throw MetadataError.invalidURL }

        let urlString: String
        if trimmed.lowercased().hasPrefix("http://") || trimmed.lowercased().hasPrefix("https://") {
            urlString = trimmed
        } else {
            urlString = "https://\(trimmed)"
        }

        guard let url = URL(string: urlString), let host = url.host?.lowercased() else {
            throw MetadataError.invalidURL
        }

        let cleanDomain = host.hasPrefix("www.") ? String(host.dropFirst(4)) : host
        let guessedType = detectType(url: url, domain: cleanDomain, title: "", description: "")
        let fallbackFavicon = "https://www.google.com/s2/favicons?domain=\(cleanDomain)&sz=128"

        var request = URLRequest(url: url)
        request.timeoutInterval = 12
        request.setValue(
            "Mozilla/5.0 (iPhone; CPU iPhone OS 17_0 like Mac OS X) AppleWebKit/605.1.15 (KHTML, like Gecko) Version/17.0 Mobile/15E148 Safari/604.1",
            forHTTPHeaderField: "User-Agent"
        )
        request.setValue("text/html,application/xhtml+xml;q=0.9,*/*;q=0.8", forHTTPHeaderField: "Accept")
        request.setValue("zh-CN,zh;q=0.9,en;q=0.8", forHTTPHeaderField: "Accept-Language")

        do {
            let (data, response) = try await URLSession.shared.data(for: request)
            if let http = response as? HTTPURLResponse, !(200...399).contains(http.statusCode) {
                return PageMetadata(
                    normalizedURL: url.absoluteString,
                    domain: cleanDomain,
                    title: cleanDomain,
                    description: "未能自动读取网页正文（HTTP \(http.statusCode)），你可以手动补充标题或摘要。",
                    imageURL: nil,
                    faviconURL: fallbackFavicon,
                    siteName: cleanDomain,
                    bodyExcerpt: "",
                    guessedType: guessedType
                )
            }

            let html = decodeHTML(data: data, response: response)
            let ogTitle = extractMeta(html: html, attribute: "property", name: "og:title")
                ?? extractMeta(html: html, attribute: "name", name: "twitter:title")
            let pageTitle = extractTitle(html: html)
            let finalTitle = cleanText(ogTitle ?? pageTitle ?? cleanDomain)

            let ogDesc = extractMeta(html: html, attribute: "property", name: "og:description")
                ?? extractMeta(html: html, attribute: "name", name: "description")
                ?? extractMeta(html: html, attribute: "name", name: "twitter:description")
            let finalDesc = cleanText(ogDesc ?? "")

            let ogImageRaw = extractMeta(html: html, attribute: "property", name: "og:image")
                ?? extractMeta(html: html, attribute: "name", name: "twitter:image")
            let finalImage = resolveURL(raw: ogImageRaw, relativeTo: url)

            let siteName = cleanText(extractMeta(html: html, attribute: "property", name: "og:site_name") ?? cleanDomain)
            let bodyExcerpt = extractBodyText(html: html)
            let refinedType = detectType(url: url, domain: cleanDomain, title: finalTitle, description: finalDesc)

            return PageMetadata(
                normalizedURL: url.absoluteString,
                domain: cleanDomain,
                title: finalTitle.isEmpty ? cleanDomain : finalTitle,
                description: finalDesc,
                imageURL: finalImage,
                faviconURL: fallbackFavicon,
                siteName: siteName,
                bodyExcerpt: String(bodyExcerpt.prefix(3000)),
                guessedType: refinedType
            )
        } catch {
            // Even when blocked or offline, return a usable skeleton card so user can save anyway
            return PageMetadata(
                normalizedURL: url.absoluteString,
                domain: cleanDomain,
                title: url.lastPathComponent.isEmpty || url.lastPathComponent == "/" ? cleanDomain : url.lastPathComponent,
                description: "暂时无法访问该网页，已先保存基础链接信息。",
                imageURL: nil,
                faviconURL: fallbackFavicon,
                siteName: cleanDomain,
                bodyExcerpt: "",
                guessedType: guessedType
            )
        }
    }

    private func decodeHTML(data: Data, response: URLResponse) -> String {
        if let utf8 = String(data: data, encoding: .utf8) {
            return utf8
        }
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
            guard let regex = try? NSRegularExpression(pattern: pattern, options: [.caseInsensitive, .dotMatchesLineSeparators]) else {
                continue
            }
            let range = NSRange(html.startIndex..., in: html)
            if let match = regex.firstMatch(in: html, range: range),
               let contentRange = Range(match.range(at: 1), in: html) {
                let val = String(html[contentRange]).trimmingCharacters(in: .whitespacesAndNewlines)
                if !val.isEmpty { return val }
            }
        }
        return nil
    }

    private func extractBodyText(html: String) -> String {
        var cleaned = html
        let stripPatterns = [
            "<script[^>]*>.*?</script>",
            "<style[^>]*>.*?</style>",
            "<noscript[^>]*>.*?</noscript>",
            "<!--.*?-->",
            "<svg[^>]*>.*?</svg>",
            "<[^>]+>"
        ]
        for pattern in stripPatterns {
            if let regex = try? NSRegularExpression(pattern: pattern, options: [.caseInsensitive, .dotMatchesLineSeparators]) {
                cleaned = regex.stringByReplacingMatches(in: cleaned, range: NSRange(cleaned.startIndex..., in: cleaned), withTemplate: " ")
            }
        }
        return cleanText(cleaned)
    }

    private func cleanText(_ input: String) -> String {
        var text = input
        let entities: [String: String] = [
            "&amp;": "&",
            "&lt;": "<",
            "&gt;": ">",
            "&quot;": "\"",
            "&#39;": "'",
            "&apos;": "'",
            "&nbsp;": " ",
            "&mdash;": "—",
            "&ndash;": "–",
            "&hellip;": "…"
        ]
        for (k, v) in entities {
            text = text.replacingOccurrences(of: k, with: v)
        }
        return text
            .components(separatedBy: .whitespacesAndNewlines)
            .filter { !$0.isEmpty }
            .joined(separator: " ")
            .trimmingCharacters(in: .whitespacesAndNewlines)
    }

    private func resolveURL(raw: String?, relativeTo base: URL) -> String? {
        guard let raw = raw?.trimmingCharacters(in: .whitespacesAndNewlines), !raw.isEmpty else {
            return nil
        }
        if raw.hasPrefix("//") {
            return "https:\(raw)"
        }
        if let resolved = URL(string: raw, relativeTo: base)?.absoluteURL {
            if resolved.scheme == "http" || resolved.scheme == "https" {
                return resolved.absoluteString
            }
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
        if domain.contains("dribbble.com") || domain.contains("behance.net") || domain.contains("figma.com") || domain.contains("pinterest.com") || domain.contains("unsplash.com") || domain.contains("zcool.com.cn") || domain.contains("huaban.com") || domain.contains("awwwards.com") {
            return .design
        }
        let toolHints = ["tool", "app.", "convert", "generator", "calculator", "editor", "excalidraw", "notion.so", "linear.app", "canva", "remove.bg", "regex", "json", "在线工具", "生成器", "转换器", "效率工具", "工作台"]
        if toolHints.contains(where: { combined.contains($0) }) {
            return .tool
        }
        return .article
    }
}
