# MemoWeb (iOS / SwiftUI)

> 把每一个曾经打动你的网页，变成随时愿意重新翻开的卡片。

MemoWeb 是一款面向 iOS 17+ 的原生 SwiftUI 个人网页知识库应用。灵感来源于轻哩（LiLite）的原生流畅质感：克制、清爽、顺手、好看。

## 核心功能

- **自适应智能卡片**：自动识别并切换 5 种专属卡片样式（`文章` / `工具` / `视频` / `设计` / `开源`）。
- **今日重温**：每天从你的未读库里捞出最久未看的内容，告别“存了吃灰”。
- **一键抓取与 AI 总结**：粘贴链接自动抓标题、封面、描述、正文与站点图标；支持配置任意 OpenAI 兼容 API（OpenAI、DeepSeek、Gemini 兼容端点、硅基流动等）提炼**一句话核心 + 3 个要点 + 自动标签**，留空也能使用内置智能规则。
- **沉浸阅读与随手笔记**：内置 `SFSafariViewController` 打开原网页、复制、分享、收藏、已读归档与个人笔记。
- **本地存储与备份**：基于 `SwiftData` 持久化，支持一键导出 JSON 备份，5 套主题色 + 深浅色模式自适应。

## 云端编译（GitHub Actions）

仓库已内置 `.github/workflows/build-ipa.yml`：
- 推送到 `main` 分支或手动触发 `workflow_dispatch` 后，GitHub Actions 会在云端 `macos-15` 上使用 XcodeGen 生成工程并编译未签名安装包 `MemoWeb-unsigned.ipa`。
- 前往仓库 **Actions → 最新成功构建 → Artifacts** 即可下载 `MemoWeb-unsigned-ipa`，使用 SideStore / AltStore / Sideloadly / TrollStore 等侧载工具安装到 iPhone。
- 推送 `v*` 标签（如 `v1.0.0`）时会自动创建 Release 并附上 IPA。

## 目录结构

```text
MemoWeb/
├── MemoWebApp.swift            # 应用入口与 SwiftData 容器
├── Models/WebItem.swift        # 数据模型、内容类型与主题枚举
├── Services/
│   ├── MetadataService.swift   # 网页元数据抓取与类型识别
│   ├── AIService.swift         # OpenAI 兼容摘要引擎 + 本地兜底规则
│   └── SampleData.swift        # 首次启动示例卡片
├── Views/
│   ├── MainTabView.swift       # 三栏导航与悬浮添加按钮
│   ├── HomeView.swift          # 发现页、今日重温、搜索与筛选
│   ├── AddLinkSheet.swift      # 粘贴链接、自动预览与微调
│   ├── ItemDetailView.swift    # 卡片详情、笔记与 Safari 内置浏览
│   ├── CollectionsView.swift   # 智能合集、类型网格与标签云
│   ├── SettingsView.swift      # 主题外观、AI 配置与 JSON 备份
│   └── Components/             # 自适应卡片与设计系统组件
└── Assets.xcassets/            # AppIcon 与 AccentColor
```
