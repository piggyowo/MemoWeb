# MemoWeb (iOS / SwiftUI)

> 把每一个曾经打动你的网页，变成随时愿意重新翻开的卡片。

MemoWeb 是一款面向 iOS 17+ 的原生 SwiftUI 个人网页知识库应用，采用**悬浮毛玻璃（Liquid Glass）视觉语言 + 模块化长期维护架构**。

## 核心亮点（v2.0.0）

- **悬浮毛玻璃壳 & 氛围背景**：自定义 `FloatingTabBar`（`matchedGeometryEffect` 滑动胶囊 + 内置 `+` 按钮）与随主题色过渡的多层 `AmbientBackground`。
- **5 套差异化编辑感卡片**：自动识别 `文章` / `工具` / `视频` / `设计` / `开源`，并针对每种类型定制排版重心。
- **细腻微交互**：按压缩放回弹（`ScalePressButtonStyle`）、网页抓取骨架屏（`ShimmerSkeletonCard`）、归档/删除/已读一键**撤销 Toast**。
- **URL 规范化 + 纯净阅读器**：自动剔除追踪参数与重复检测；详情页支持「卡片摘要 / 纯净正文 / 内置 Safari」无缝切换。
- **OpenAI 兼容 AI 摘要**：支持 OpenAI、DeepSeek、Gemini 兼容端点、硅基流动等；未填写 API Key 时使用内置智能规则兜底。
- **完整双向备份**：基于 `SwiftData` 本地持久化，支持 JSON **导出 + 导入**自动去重。

## 工程结构

```text
MemoWeb/
├── App/MemoWebApp.swift                  # 入口、容器、全局主题与 Toast 挂载
├── Core/
│   ├── DesignSystem/                     # Token、氛围背景、悬浮导航、动效与徽章
│   └── Persistence/WebItem.swift         # SwiftData 模型与导入/导出 DTO
├── Services/                             # MetadataService / AIService / BackupService / SampleData
├── Features/
│   ├── Home/                             # 发现页、今日重温与 5 类自适应卡片
│   ├── Capture/                          # 添加链接、骨架屏与重复提示
│   ├── Reader/                           # 详情、纯净正文阅读器与 Safari
│   ├── Collections/                      # 状态概览、类型宫格与标签云
│   └── Settings/                         # 主题外观、AI 配置与双向 JSON 备份
└── Assets.xcassets/
```

## 下载与安装

前往 **[Releases](https://github.com/piggyowo/MemoWeb/releases)** 直接下载最新 `MemoWeb-unsigned.ipa`，使用 SideStore / AltStore / Sideloadly / TrollStore 安装到 iPhone（iOS 17+）。

更新记录见 [CHANGELOG.md](./CHANGELOG.md)。
