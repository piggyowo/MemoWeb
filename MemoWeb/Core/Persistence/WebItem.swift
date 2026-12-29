import SwiftUI
import SwiftData

enum WebItemType: String, Codable, CaseIterable, Identifiable {
    case article
    case tool
    case video
    case design
    case repo

    var id: String { rawValue }

    var label: String {
        switch self {
        case .article: return "文章"
        case .tool: return "工具"
        case .video: return "视频"
        case .design: return "设计"
        case .repo: return "开源"
        }
    }

    var systemImage: String {
        switch self {
        case .article: return "doc.text.fill"
        case .tool: return "wrench.and.screwdriver.fill"
        case .video: return "play.rectangle.fill"
        case .design: return "sparkles.rectangle.stack.fill"
        case .repo: return "chevron.left.forwardslash.chevron.right"
        }
    }

    var tintColor: Color {
        switch self {
        case .article: return Color(red: 0.22, green: 0.49, blue: 0.96)
        case .tool: return Color(red: 0.07, green: 0.65, blue: 0.52)
        case .video: return Color(red: 0.93, green: 0.30, blue: 0.43)
        case .design: return Color(red: 0.56, green: 0.36, blue: 0.96)
        case .repo: return Color(red: 0.93, green: 0.53, blue: 0.14)
        }
    }

    var subtitlePlaceholder: String {
        switch self {
        case .article: return "长文 · 教程 · 资讯"
        case .tool: return "工具 · 效率 · 导航"
        case .video: return "视频 · 播客 · 演讲"
        case .design: return "灵感 · 视觉 · 作品"
        case .repo: return "开源 · 代码 · 仓库"
        }
    }
}

@Model
final class WebItem {
    var id: UUID
    var urlString: String
    var domain: String
    var title: String
    var oneLineSummary: String
    var keyPointsData: Data
    var tagsData: Data
    var typeRaw: String
    var imageURLString: String?
    var faviconURLString: String?
    var readingMinutes: Int
    var personalNote: String
    var cleanBodyText: String = ""
    var isRead: Bool
    var isFavorite: Bool
    var isArchived: Bool
    var createdAt: Date
    var lastReviewedAt: Date?

    init(
        id: UUID = UUID(),
        urlString: String,
        domain: String,
        title: String,
        oneLineSummary: String,
        keyPoints: [String] = [],
        tags: [String] = [],
        type: WebItemType = .article,
        imageURLString: String? = nil,
        faviconURLString: String? = nil,
        readingMinutes: Int = 3,
        personalNote: String = "",
        cleanBodyText: String = "",
        isRead: Bool = false,
        isFavorite: Bool = false,
        isArchived: Bool = false,
        createdAt: Date = Date(),
        lastReviewedAt: Date? = nil
    ) {
        self.id = id
        self.urlString = urlString
        self.domain = domain
        self.title = title
        self.oneLineSummary = oneLineSummary
        self.keyPointsData = (try? JSONEncoder().encode(keyPoints)) ?? Data()
        self.tagsData = (try? JSONEncoder().encode(tags)) ?? Data()
        self.typeRaw = type.rawValue
        self.imageURLString = imageURLString
        self.faviconURLString = faviconURLString
        self.readingMinutes = readingMinutes
        self.personalNote = personalNote
        self.cleanBodyText = cleanBodyText
        self.isRead = isRead
        self.isFavorite = isFavorite
        self.isArchived = isArchived
        self.createdAt = createdAt
        self.lastReviewedAt = lastReviewedAt
    }

    var itemType: WebItemType {
        get { WebItemType(rawValue: typeRaw) ?? .article }
        set { typeRaw = newValue.rawValue }
    }

    var keyPoints: [String] {
        get { (try? JSONDecoder().decode([String].self, from: keyPointsData)) ?? [] }
        set { keyPointsData = (try? JSONEncoder().encode(newValue)) ?? Data() }
    }

    var tags: [String] {
        get { (try? JSONDecoder().decode([String].self, from: tagsData)) ?? [] }
        set { tagsData = (try? JSONEncoder().encode(newValue)) ?? Data() }
    }

    var url: URL? {
        URL(string: urlString)
    }

    private static let relativeFormatter: RelativeDateTimeFormatter = {
        let formatter = RelativeDateTimeFormatter()
        formatter.locale = Locale(identifier: "zh_CN")
        formatter.unitsStyle = .short
        return formatter
    }()

    var formattedDate: String {
        Self.relativeFormatter.localizedString(for: createdAt, relativeTo: Date())
    }
}

struct WebItemDTO: Codable {
    var urlString: String
    var domain: String
    var title: String
    var oneLineSummary: String
    var keyPoints: [String]
    var tags: [String]
    var typeRaw: String
    var imageURLString: String?
    var faviconURLString: String?
    var readingMinutes: Int
    var personalNote: String
    var cleanBodyText: String?
    var isRead: Bool
    var isFavorite: Bool
    var isArchived: Bool
    var createdAt: Date

    init(from item: WebItem) {
        self.urlString = item.urlString
        self.domain = item.domain
        self.title = item.title
        self.oneLineSummary = item.oneLineSummary
        self.keyPoints = item.keyPoints
        self.tags = item.tags
        self.typeRaw = item.typeRaw
        self.imageURLString = item.imageURLString
        self.faviconURLString = item.faviconURLString
        self.readingMinutes = item.readingMinutes
        self.personalNote = item.personalNote
        self.cleanBodyText = item.cleanBodyText
        self.isRead = item.isRead
        self.isFavorite = item.isFavorite
        self.isArchived = item.isArchived
        self.createdAt = item.createdAt
    }

    func toModel() -> WebItem {
        WebItem(
            urlString: urlString,
            domain: domain,
            title: title,
            oneLineSummary: oneLineSummary,
            keyPoints: keyPoints,
            tags: tags,
            type: WebItemType(rawValue: typeRaw) ?? .article,
            imageURLString: imageURLString,
            faviconURLString: faviconURLString,
            readingMinutes: readingMinutes,
            personalNote: personalNote,
            cleanBodyText: cleanBodyText ?? "",
            isRead: isRead,
            isFavorite: isFavorite,
            isArchived: isArchived,
            createdAt: createdAt
        )
    }
}
