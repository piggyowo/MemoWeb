import Foundation
import SwiftData

enum SampleData {
    @MainActor
    static func seedIfNeeded(context: ModelContext) {
        let descriptor = FetchDescriptor<WebItem>()
        let count = (try? context.fetchCount(descriptor)) ?? 0
        guard count == 0 else { return }

        insertSamples(into: context)
    }

    @MainActor
    static func insertSamples(into context: ModelContext) {
        let samples: [WebItem] = [
            WebItem(
                urlString: "https://developer.apple.com/documentation/swiftui",
                domain: "developer.apple.com",
                title: "SwiftUI 官方设计指南：打造流畅原生交互",
                oneLineSummary: "苹果官方 SwiftUI 文档入口，涵盖布局、动画、SwiftData 与毛玻璃材质最佳实践。",
                keyPoints: [
                    "声明式语法让界面状态和动效逻辑高度一致",
                    "配合 Material 与连续圆角即可做出原生质感",
                    "内置 SwiftData 持久化，零样板代码保存本地数据"
                ],
                tags: ["iOS", "SwiftUI", "官方文档"],
                type: .article,
                readingMinutes: 6,
                isFavorite: true,
                createdAt: Calendar.current.date(byAdding: .day, value: -3, to: Date()) ?? Date()
            ),
            WebItem(
                urlString: "https://excalidraw.com",
                domain: "excalidraw.com",
                title: "Excalidraw · 手绘风在线白板",
                oneLineSummary: "打开即用的极简手绘流程图与头脑风暴工具，画架构图和产品草图超顺手。",
                keyPoints: [
                    "免登录开画，支持一键导出 PNG / SVG",
                    "天然手绘风格，演示想法不显死板",
                    "支持本地加密保存与多人实时协作"
                ],
                tags: ["效率工具", "白板", "草图"],
                type: .tool,
                readingMinutes: 1,
                createdAt: Calendar.current.date(byAdding: .day, value: -5, to: Date()) ?? Date()
            ),
            WebItem(
                urlString: "https://github.com/liuliuya2333/LiLite",
                domain: "github.com",
                title: "liuliuya2333/LiLite · 轻哩",
                oneLineSummary: "采用 SwiftUI 与双播放内核打造的 B 站第三方客户端，界面清爽且动效细腻。",
                keyPoints: [
                    "内置 mpv 与 AVPlayer 双播放内核可自由切换",
                    "原生 iOS 视觉风格，克制干净无多余干扰",
                    "通过 GitHub Actions 云端编译发布 IPA"
                ],
                tags: ["开源", "SwiftUI", "灵感参考"],
                type: .repo,
                readingMinutes: 3,
                isFavorite: true,
                createdAt: Calendar.current.date(byAdding: .day, value: -2, to: Date()) ?? Date()
            ),
            WebItem(
                urlString: "https://mobbin.com",
                domain: "mobbin.com",
                title: "Mobbin · 真实 App 界面灵感库",
                oneLineSummary: "按交互流程收录全球顶尖 iOS/Web 应用截图，做界面和找参考时的必备宝库。",
                keyPoints: [
                    "可按页面类型（首页、卡片、设置页）精准检索",
                    "覆盖完整用户流程，不只是单张静态海报",
                    "适合研究留白、字号层级和微交互细节"
                ],
                tags: ["设计", "UI/UX", "灵感"],
                type: .design,
                readingMinutes: 2,
                createdAt: Calendar.current.date(byAdding: .day, value: -7, to: Date()) ?? Date()
            ),
            WebItem(
                urlString: "https://www.bilibili.com",
                domain: "bilibili.com",
                title: "如何把一个个人想法打磨成用着舒服的 App",
                oneLineSummary: "示例视频卡片：演示视频类链接在 MemoWeb 中的专属卡片排版与播放入口。",
                keyPoints: [
                    "先做 20% 最高频的核心体验，砍掉花哨功能",
                    "用统一圆角、间距与触觉反馈建立手感",
                    "把「存下」和「重新遇到」闭环打通"
                ],
                tags: ["视频", "产品思维", "示例"],
                type: .video,
                readingMinutes: 8,
                createdAt: Calendar.current.date(byAdding: .day, value: -1, to: Date()) ?? Date()
            )
        ]

        for item in samples {
            context.insert(item)
        }
        try? context.save()
    }
}
