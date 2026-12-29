import SwiftUI

struct AdaptiveWebCard: View {
    let item: WebItem

    var body: some View {
        Group {
            switch item.itemType {
            case .tool: toolCard
            case .repo: repoCard
            case .video: videoCard
            case .design: designCard
            case .article: articleCard
            }
        }
        .glassCard(cornerRadius: MemoTokens.Radius.card)
        .opacity(item.isRead ? 0.72 : 1.0)
    }

    private var metaHeader: some View {
        HStack(spacing: 8) {
            TypeBadge(type: item.itemType, compact: true)
            Text(item.domain)
                .font(.caption.weight(.medium))
                .foregroundStyle(.secondary)
                .lineLimit(1)
            Spacer()
            if item.isFavorite {
                Image(systemName: "heart.fill")
                    .font(.caption)
                    .foregroundStyle(.pink)
            }
            if item.isRead {
                Image(systemName: "checkmark.circle.fill")
                    .font(.caption)
                    .foregroundStyle(.green)
            } else {
                Text("\(item.readingMinutes) 分钟")
                    .font(.caption2.weight(.medium))
                    .foregroundStyle(.tertiary)
            }
        }
    }

    private var tagsStrip: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 6) {
                ForEach(item.tags.prefix(4), id: \.self) { tag in
                    TagPill(title: tag, tint: item.itemType.tintColor.opacity(0.9))
                }
            }
        }
    }

    private var articleCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            metaHeader
            HStack(alignment: .top, spacing: 12) {
                VStack(alignment: .leading, spacing: 6) {
                    Text(item.title)
                        .font(.system(size: 16.5, weight: .bold))
                        .foregroundStyle(.primary)
                        .lineLimit(2)
                        .multilineTextAlignment(.leading)

                    Text(item.oneLineSummary)
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                        .lineSpacing(2)
                        .lineLimit(2)
                        .multilineTextAlignment(.leading)
                }

                if let img = item.imageURLString, let url = URL(string: img) {
                    AsyncImage(url: url) { phase in
                        if case .success(let image) = phase {
                            image
                                .resizable()
                                .scaledToFill()
                                .frame(width: 82, height: 82)
                                .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                        }
                    }
                }
            }
            if !item.tags.isEmpty { tagsStrip }
        }
        .padding(18)
    }

    private var toolCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 12) {
                FaviconBadge(urlString: item.faviconURLString, fallbackType: .tool, size: 50)
                VStack(alignment: .leading, spacing: 3) {
                    Text(item.title)
                        .font(.system(size: 16, weight: .bold))
                        .lineLimit(1)
                    Text(item.domain)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                Spacer()
                if item.isFavorite {
                    Image(systemName: "heart.fill")
                        .font(.caption)
                        .foregroundStyle(.pink)
                }
                Image(systemName: "arrow.up.right.circle.fill")
                    .font(.title3)
                    .foregroundStyle(WebItemType.tool.tintColor.opacity(0.85))
            }

            Text(item.oneLineSummary)
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .lineSpacing(2)
                .lineLimit(2)

            if !item.tags.isEmpty { tagsStrip }
        }
        .padding(18)
    }

    private var repoCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            metaHeader
            HStack(spacing: 10) {
                ZStack {
                    RoundedRectangle(cornerRadius: 10, style: .continuous)
                        .fill(WebItemType.repo.tintColor.opacity(0.15))
                        .frame(width: 34, height: 34)
                    Image(systemName: "chevron.left.forwardslash.chevron.right")
                        .font(.system(size: 14, weight: .bold))
                        .foregroundStyle(WebItemType.repo.tintColor)
                }
                Text(item.title)
                    .font(.system(size: 15.5, weight: .bold, design: .monospaced))
                    .foregroundStyle(.primary)
                    .lineLimit(2)
            }

            Text(item.oneLineSummary)
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .lineSpacing(2)
                .lineLimit(2)

            if !item.tags.isEmpty { tagsStrip }
        }
        .padding(18)
        .overlay(alignment: .leading) {
            RoundedRectangle(cornerRadius: 3)
                .fill(WebItemType.repo.tintColor)
                .frame(width: 4)
                .padding(.vertical, 20)
        }
    }

    private var videoCard: some View {
        VStack(alignment: .leading, spacing: 0) {
            ZStack {
                if let img = item.imageURLString, let url = URL(string: img) {
                    AsyncImage(url: url) { phase in
                        switch phase {
                        case .success(let image):
                            image.resizable().scaledToFill()
                        default:
                            videoBannerGradient
                        }
                    }
                } else {
                    videoBannerGradient
                }

                LinearGradient(colors: [.clear, Color.black.opacity(0.35)], startPoint: .center, endPoint: .bottom)

                Circle()
                    .fill(.ultraThinMaterial)
                    .frame(width: 48, height: 48)
                    .overlay {
                        Image(systemName: "play.fill")
                            .font(.system(size: 18, weight: .bold))
                            .foregroundStyle(.white)
                            .offset(x: 2)
                    }
                    .overlay(Circle().strokeBorder(Color.white.opacity(0.45), lineWidth: 0.9))
            }
            .frame(height: item.imageURLString == nil ? 96 : 156)
            .frame(maxWidth: .infinity)
            .clipped()
            .clipShape(UnevenRoundedRectangle(topLeadingRadius: MemoTokens.Radius.card, topTrailingRadius: MemoTokens.Radius.card, style: .continuous))

            VStack(alignment: .leading, spacing: 9) {
                metaHeader
                Text(item.title)
                    .font(.system(size: 16, weight: .bold))
                    .lineLimit(2)
                Text(item.oneLineSummary)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .lineLimit(2)
                if !item.tags.isEmpty { tagsStrip }
            }
            .padding(16)
        }
    }

    private var videoBannerGradient: some View {
        LinearGradient(
            colors: [WebItemType.video.tintColor.opacity(0.92), Color(red: 0.42, green: 0.25, blue: 0.88).opacity(0.92)],
            startPoint: .topLeading,
            endPoint: .bottomTrailing
        )
    }

    private var designCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            if let img = item.imageURLString, let url = URL(string: img) {
                AsyncImage(url: url) { phase in
                    if case .success(let image) = phase {
                        image
                            .resizable()
                            .scaledToFill()
                            .frame(height: 166)
                            .frame(maxWidth: .infinity)
                            .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
                    }
                }
            } else {
                RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .fill(
                        LinearGradient(
                            colors: [WebItemType.design.tintColor.opacity(0.22), Color.pink.opacity(0.14)],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
                    .frame(height: 76)
                    .overlay(alignment: .leading) {
                        HStack(spacing: 10) {
                            Image(systemName: "sparkles.rectangle.stack.fill")
                                .font(.title2)
                                .foregroundStyle(WebItemType.design.tintColor)
                            Text("视觉灵感卡片")
                                .font(.subheadline.weight(.semibold))
                                .foregroundStyle(.primary.opacity(0.8))
                        }
                        .padding(.horizontal, 16)
                    }
            }

            metaHeader
            Text(item.title)
                .font(.system(size: 16, weight: .bold))
                .lineLimit(2)
            Text(item.oneLineSummary)
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .lineLimit(2)
            if !item.tags.isEmpty { tagsStrip }
        }
        .padding(16)
    }
}

struct ReviewSpotlightCard: View {
    let item: WebItem

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                TypeBadge(type: item.itemType, compact: true)
                Spacer()
                Text(item.formattedDate)
                    .font(.caption2.weight(.medium))
                    .foregroundStyle(.secondary)
            }

            Text(item.title)
                .font(.system(size: 15.5, weight: .bold))
                .foregroundStyle(.primary)
                .lineLimit(2)

            Text(item.oneLineSummary)
                .font(.caption)
                .foregroundStyle(.secondary)
                .lineLimit(2)

            Spacer(minLength: 0)

            HStack(spacing: 7) {
                FaviconBadge(urlString: item.faviconURLString, fallbackType: item.itemType, size: 20)
                Text(item.domain)
                    .font(.caption2.weight(.medium))
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
                Spacer()
                Image(systemName: "chevron.right")
                    .font(.system(size: 10, weight: .bold))
                    .foregroundStyle(.tertiary)
            }
        }
        .padding(16)
        .frame(width: 248, height: 164, alignment: .topLeading)
        .background(
            RoundedRectangle(cornerRadius: 22, style: .continuous)
                .fill(
                    LinearGradient(
                        colors: [item.itemType.tintColor.opacity(0.18), Color.clear],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                )
        )
        .glassCard(cornerRadius: 22, opacity: 0.65)
    }
}
