# Changelog

All notable changes to MemoWeb will be documented in this file.

## [2.1.0] - 2026-12-29

### Changed
- **全面对齐轻哩（LiLite）原生架构**：
  - 移除手搓假 `FloatingTabBar`，回归纯原生 `TabView` + `NavigationStack`，天然拥有系统级切换动画、手势返回与滚动边缘玻璃，彻底消除卡顿与死锁。
  - 引入 `MemoGlass`（对标 LiLite `NativeGlass.swift`）：**玻璃只用在控件层，阅读与卡片表面保持干净利落**；iOS 26+ 自动启用原生 `.glassEffect()`，iOS 17–18 自动回退到系统材质。
  - 对齐轻哩圆角规范：`cardRadius = 18`、`panelRadius = 26`、`thumbRadius = 10`。
  - Toast 改为对标 LiLite `AppToast.swift` 的**顶部滑落玻璃胶囊**（`.snappy(duration: 0.35)`、不拦截手势）。
  - 复用静态 `RelativeDateTimeFormatter`（对标 LiLite 性能审计建议）。
  - GitHub Actions 工作流自动探测并优先选用 **Xcode 26**（若镜像预装）以启用原生 iOS 26 Liquid Glass SDK。

## [2.0.1] - 2026-12-29

### Fixed
- **彻底修复切换 Tab 后卡死的问题**：`RootShellView` 改为常驻 `ZStack`（避免反复销毁重建 `NavigationStack` + `.searchable` + `@Query` 触发的 iOS 死锁与卡顿），同时保留滚动位置。
- **大幅降低 GPU 开销**：`AmbientBackground` 去掉 3 个超大半径 `.blur(radius: 72~90)` 离屏模糊，改用零开销柔和 `RadialGradient`；`glassCard` 仅在悬浮导航栏与 Toast 上启用实时 `.ultraThinMaterial`，列表卡片改为高质感半透明层叠表面，滑动丝滑流畅。
- **动画范围收敛**：`FloatingTabBar` 的 `matchedGeometryEffect` 仅作用于胶囊导航栏内部，不再驱动整页视图重排。
- **修复纯净阅读器重复段落 ID 隐患**：改用索引作为 `ForEach` 稳定标识。

## [2.0.0] - 2026-12-29

### Added
- **Liquid Glass 设计系统**（`Core/DesignSystem`）：统一 Token、多层氛围渐变背景（`AmbientBackground`）、高光描边毛玻璃卡片（`glassCard`）。
- **悬浮毛玻璃胶囊导航栏**（`FloatingTabBar`）：`matchedGeometryEffect` 滑动高亮胶囊 + 内置主题渐变 `+` 添加按钮。
- **按压回弹与骨架屏**：全局 `ScalePressButtonStyle` 微动效、`ShimmerSkeletonCard` 抓取加载动画。
- **撤销式 Toast 中心**（`ToastCenter`）：标记已读、归档、删除后弹出底部毛玻璃提示条，支持一键撤销。
- **URL 规范化与去重**：自动清理 `utm_*`、`spm`、`fbclid`、`vd_source` 等追踪参数，添加前提示重复链接。
- **纯净正文阅读器**：详情页新增「卡片摘要 / 纯净正文」分段切换，保留去噪后的分段正文供沉浸阅读。
- **JSON 双向备份**（`BackupService`）：支持导出 + 粘贴 JSON 导入恢复并自动去重。
- **5 套主题色渐变方案**：晴空海浪、暮光紫雾、森林薄荷、琥珀暖阳、极简石墨。

### Changed
- **模块化目录重构**：拆分 `App / Core / Services / Features` 清晰分层，为长期维护（Share Extension / WebDAV / Android 互通）打下基础。
- **CI 防重复队列**：GitHub Actions 工作流加入 `concurrency`，自动取消同一分支上的旧排队任务。

## [1.0.0] - 2026-12-29

### Added
- 首个公开可运行 SwiftUI iOS 版本：自适应 5 类网站卡片、今日重温、AI 兼容摘要、合集标签与基础设置页。
