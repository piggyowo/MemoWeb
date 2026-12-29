import Foundation
import SwiftData

enum BackupService {
    static func exportJSON(items: [WebItem]) -> String? {
        let dtos = items.map { WebItemDTO(from: $0) }
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        encoder.dateEncodingStrategy = .iso8601
        guard let data = try? encoder.encode(dtos) else { return nil }
        return String(data: data, encoding: .utf8)
    }

    @MainActor
    static func importJSON(_ jsonText: String, into context: ModelContext, existing: [WebItem]) throws -> Int {
        guard let data = jsonText.data(using: .utf8) else {
            throw NSError(domain: "BackupService", code: 1, userInfo: [NSLocalizedDescriptionKey: "无法读取 JSON 文本"])
        }
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        let dtos = try decoder.decode([WebItemDTO].self, from: data)
        let existingURLs = Set(existing.map { $0.urlString })

        var inserted = 0
        for dto in dtos where !existingURLs.contains(dto.urlString) {
            context.insert(dto.toModel())
            inserted += 1
        }
        try context.save()
        return inserted
    }
}
