import Foundation
import SwiftData

enum SampleData {
    @MainActor
    static func seedIfNeeded(context: ModelContext) {
        let count = (try? context.fetchCount(FetchDescriptor<WebItem>())) ?? 0
        guard count == 0 else { return }
        insertSamples(into: context)
    }

    @MainActor
    static func insertSamples(into context: ModelContext) {
        let existing = (try? context.fetch(FetchDescriptor<WebItem>())) ?? []
        let existingURLs = Set(existing.map { $0.urlString })

        let samples: [WebItem] = [
            WebItem(
                urlString: "https://developer.apple.com/documentation/swiftui",
                domain: "developer.apple.com",
                title: "SwiftUI 设计指南：打造丝滑的原生手感",
                oneLineSummary: "苹果官方界面开发核心文档，涵盖布局、弹性动效、毛玻璃材质与 SwiftData 本地持久化。",
                keyPoints: [
                    "声明式视图与状态绑定让动画 transitions 自然流畅",
                    "配合 Material 与连续圆角即可做出通透质感",
                    "SwiftData 让长期维护本地知识库几乎零样板代码"
                ],
                tags: ["iOS", "SwiftUI", "官方文档"],
                type: .article,
                readingMinutes: 6,
                cleanBodyText: "SwiftUI 提供了一套面向所有 Apple 平台的声明式界面框架。\n\n在打造高质量应用时，除了功能完整性，更重要的是统一的视觉节奏：包括圆角层级、字体对比、克制的色彩运用，以及每一次点击后的轻微触觉反馈与弹性回弹。\n\n借助 MemoWeb 的「纯净阅读」视图，你可以把杂乱的网页去噪后在这里安静读完，也可以随时切换回内置 Safari 浏览原网页。",
                isFavorite: true,
                createdAt: Calendar.current.date(byAdding: .day, value: -3, to: Date()) ?? Date()
            ),
            WebItem(
                urlString: "https://excalidraw.com",
                domain: "excalidraw.com",
                title: "Excalidraw · 手绘风白板",
                oneLineSummary: "打开即用的极简手绘流程图与头脑风暴工具，画架构图和产品草图非常顺手。",
                keyPoints: [
                    "免登录开画，一键导出 PNG / SVG",
                    "自然手绘风格，演示想法轻松不死板",
                    "支持端到端加密本地保存与实时协作"
                ],
                tags: ["效率工具", "白板", "草图"],
                type: .tool,
                readingMinutes: 1,
                createdAt: Calendar.current.date(byAdding: .day, value: -5, to: Date()) ?? Date()
            ),
            WebItem(
                urlString: "https://github.com/liuliuya2333/LiLite",
                domain: "github.com",
                title: "liuliuya2333/LiLite",
                oneLineSummary: "轻哩：用 SwiftUI 与双播放内核打造的 B 站第三方客户端，清爽克制且动效细腻。",
                keyPoints: [
                    "内置 mpv 与 AVPlayer 双播放内核可自由切换",
                    "原生 iOS 视觉体系，注重留白、通透与手势体验",
                    "通过 GitHub Actions 云端自动打包发布"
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
                title: "Mobbin · 真实 App 交互灵感库",
                oneLineSummary: "按交互流程收录全球顶尖 iOS / Web 应用截图，打磨界面层级与动效细节的宝库。",
                keyPoints: [
                    "可按页面与流程精准检索成熟方案",
                    "重点看留白比例、字体字重与信息密度",
                    "适合做 MemoWeb 后续迭代的设计参照"
                ],
                tags: ["设计", "UI/UX", "灵感"],
                type: .design,
                readingMinutes: 2,
                createdAt: Calendar.current.date(byAdding: .day, value: -7, to: Date()) ?? Date()
            ),
            WebItem(
                urlString: "https://www.bilibili.com",
                domain: "bilibili.com",
                title: "把一个小想法打磨成愿意长期维护的产品",
                oneLineSummary: "示例视频卡片：演示视频类网页在 MemoWeb 中的沉浸式封面与快捷入口。",
                keyPoints: [
                    "先把 20% 最高频流程做到顺手极了",
                    "建立设计 Token 与模块分层，降低后续改造成本",
                    "用「今日重温」把收藏变成真正的收获"
                ],
                tags: ["视频", "产品思维", "示例"],
                type: .video,
                readingMinutes: 8,
                createdAt: Calendar.current.date(byAdding: .day, value: -1, to: Date()) ?? Date()
            )
        ]

        for item in samples where !existingURLs.contains(item.urlString) {
            context.insert(item)
        }
        try? context.save()
    }
}
