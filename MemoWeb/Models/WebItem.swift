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
        case .article: return Color(red: 0.24, green: 0.49, blue: 0.96)
        case .tool: return Color(red: 0.08, green: 0.66, blue: 0.54)
        case .video: return Color(red: 0.93, green: 0.32, blue: 0.42)
        case .design: return Color(red: 0.58, green: 0.38, blue: 0.96)
        case .repo: return Color(red: 0.94, green: 0.55, blue: 0.16)
        }
    }

    var subtitlePlaceholder: String {
        switch self {
        case .article: return "长文 / 教程 / 资讯"
        case .tool: return "实用工具 / 效率网站"
        case .video: return "视频 / 播客 / 演讲"
        case .design: return "灵感 / 视觉 / 作品集"
        case .repo: return "开源项目 / 技术栈"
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

    var formattedDate: String {
        let formatter = RelativeDateTimeFormatter()
        formatter.locale = Locale(identifier: "zh_CN")
        formatter.unitsStyle = .short
        return formatter.localizedString(for: createdAt, relativeTo: Date())
    }
}

struct WebItemExportDTO: Codable {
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
            isRead: isRead,
            isFavorite: isFavorite,
            isArchived: isArchived,
            createdAt: createdAt
        )
    }
}

enum AppThemeColor: String, CaseIterable, Identifiable {
    case ocean
    case indigo
    case emerald
    case rose
    case amber

    var id: String { rawValue }

    var label: String {
        switch self {
        case .ocean: return "晴空蓝"
        case .indigo: return "暮光紫"
        case .emerald: return "薄荷绿"
        case .rose: return "绯樱粉"
        case .amber: return "琥珀橙"
        }
    }

    var color: Color {
        switch self {
        case .ocean: return Color(red: 0.23, green: 0.48, blue: 0.96)
        case .indigo: return Color(red: 0.42, green: 0.36, blue: 0.95)
        case .emerald: return Color(red: 0.08, green: 0.65, blue: 0.52)
        case .rose: return Color(red: 0.92, green: 0.31, blue: 0.46)
        case .amber: return Color(red: 0.94, green: 0.55, blue: 0.14)
        }
    }
}

enum AppearanceMode: String, CaseIterable, Identifiable {
    case system
    case light
    case dark

    var id: String { rawValue }

    var label: String {
        switch self {
        case .system: return "跟随系统"
        case .light: return "浅色"
        case .dark: return "深色"
        }
    }

    var colorScheme: ColorScheme? {
        switch self {
        case .system: return nil
        case .light: return .light
        case .dark: return .dark
        }
    }
}
