import SwiftUI

struct AdaptiveWebCard: View {
    let item: WebItem

    var body: some View {
        Group {
            switch item.itemType {
            case .tool:
                toolCard
            case .repo:
                repoCard
            case .video:
                videoCard
            case .design:
                designCard
            case .article:
                articleCard
            }
        }
        .memoCard(cornerRadius: 22)
        .opacity(item.isRead ? 0.78 : 1.0)
    }

    private var headerRow: some View {
        HStack(spacing: 8) {
            TypeBadge(type: item.itemType, compact: true)
            Text(item.domain)
                .font(.caption)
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
                    .font(.caption2)
                    .foregroundStyle(.tertiary)
            }
        }
    }

    private var tagsRow: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 6) {
                ForEach(item.tags.prefix(4), id: \.self) { tag in
                    Text("#\(tag)")
                        .font(.system(size: 11, weight: .medium))
                        .foregroundStyle(.secondary)
                        .padding(.horizontal, 8)
                        .padding(.vertical, 3)
                        .background(Capsule().fill(Color.primary.opacity(0.055)))
                }
            }
        }
    }

    private var articleCard: some View {
        VStack(alignment: .leading, spacing: 11) {
            headerRow
            HStack(alignment: .top, spacing: 12) {
                VStack(alignment: .leading, spacing: 6) {
                    Text(item.title)
                        .font(.system(size: 16, weight: .semibold))
                        .foregroundStyle(.primary)
                        .lineLimit(2)
                        .multilineTextAlignment(.leading)

                    Text(item.oneLineSummary)
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                        .lineLimit(2)
                        .multilineTextAlignment(.leading)
                }

                if let imageURL = item.imageURLString, let url = URL(string: imageURL) {
                    AsyncImage(url: url) { phase in
                        if case .success(let image) = phase {
                            image
                                .resizable()
                                .scaledToFill()
                                .frame(width: 78, height: 78)
                                .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                        }
                    }
                }
            }
            if !item.tags.isEmpty { tagsRow }
        }
        .padding(16)
    }

    private var toolCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 12) {
                FaviconBadge(urlString: item.faviconURLString, fallbackType: .tool, size: 46)
                VStack(alignment: .leading, spacing: 4) {
                    HStack(spacing: 6) {
                        Text(item.title)
                            .font(.system(size: 16, weight: .semibold))
                            .lineLimit(1)
                        if item.isFavorite {
                            Image(systemName: "heart.fill")
                                .font(.caption2)
                                .foregroundStyle(.pink)
                        }
                    }
                    Text(item.domain)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                Spacer()
                TypeBadge(type: .tool, compact: true)
            }

            Text(item.oneLineSummary)
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .lineLimit(2)

            if !item.tags.isEmpty { tagsRow }
        }
        .padding(16)
    }

    private var repoCard: some View {
        VStack(alignment: .leading, spacing: 11) {
            headerRow
            HStack(spacing: 8) {
                Image(systemName: "shippingbox.fill")
                    .font(.subheadline)
                    .foregroundStyle(WebItemType.repo.tintColor)
                Text(item.title)
                    .font(.system(size: 15.5, weight: .semibold, design: .monospaced))
                    .lineLimit(2)
            }

            Text(item.oneLineSummary)
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .lineLimit(2)

            if !item.tags.isEmpty { tagsRow }
        }
        .padding(16)
        .overlay(alignment: .leading) {
            RoundedRectangle(cornerRadius: 2)
                .fill(WebItemType.repo.tintColor.opacity(0.85))
                .frame(width: 4)
                .padding(.vertical, 16)
        }
    }

    private var videoCard: some View {
        VStack(alignment: .leading, spacing: 0) {
            if let imageURL = item.imageURLString, let url = URL(string: imageURL) {
                ZStack {
                    AsyncImage(url: url) { phase in
                        switch phase {
                        case .success(let image):
                            image
                                .resizable()
                                .scaledToFill()
                        default:
                            videoPlaceholderBanner
                        }
                    }
                    .frame(height: 148)
                    .clipped()

                    Circle()
                        .fill(.ultraThinMaterial)
                        .frame(width: 46, height: 46)
                        .overlay {
                            Image(systemName: "play.fill")
                                .font(.system(size: 18, weight: .bold))
                                .foregroundStyle(.white)
                                .offset(x: 2)
                        }
                }
                .clipShape(UnevenRoundedRectangle(topLeadingRadius: 22, topTrailingRadius: 22, style: .continuous))
            } else {
                videoPlaceholderBanner
                    .frame(height: 78)
                    .clipShape(UnevenRoundedRectangle(topLeadingRadius: 22, topTrailingRadius: 22, style: .continuous))
            }

            VStack(alignment: .leading, spacing: 8) {
                headerRow
                Text(item.title)
                    .font(.system(size: 16, weight: .semibold))
                    .lineLimit(2)
                Text(item.oneLineSummary)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .lineLimit(2)
                if !item.tags.isEmpty { tagsRow }
            }
            .padding(16)
        }
    }

    private var videoPlaceholderBanner: some View {
        LinearGradient(
            colors: [
                WebItemType.video.tintColor.opacity(0.88),
                Color(red: 0.42, green: 0.24, blue: 0.85).opacity(0.88)
            ],
            startPoint: .topLeading,
            endPoint: .bottomTrailing
        )
        .overlay {
            HStack(spacing: 10) {
                Image(systemName: "play.circle.fill")
                    .font(.title2)
                Text("视频收藏卡片")
                    .font(.subheadline.weight(.semibold))
            }
            .foregroundStyle(.white.opacity(0.95))
        }
    }

    private var designCard: some View {
        VStack(alignment: .leading, spacing: 11) {
            if let imageURL = item.imageURLString, let url = URL(string: imageURL) {
                AsyncImage(url: url) { phase in
                    if case .success(let image) = phase {
                        image
                            .resizable()
                            .scaledToFill()
                            .frame(height: 152)
                            .frame(maxWidth: .infinity)
                            .clipShape(RoundedRectangle(cornerRadius: 15, style: .continuous))
                    }
                }
            }

            headerRow

            Text(item.title)
                .font(.system(size: 16, weight: .semibold))
                .lineLimit(2)

            Text(item.oneLineSummary)
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .lineLimit(2)

            if !item.tags.isEmpty { tagsRow }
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
                    .font(.caption2)
                    .foregroundStyle(.secondary)
            }

            Text(item.title)
                .font(.system(size: 15, weight: .semibold))
                .lineLimit(2)
                .foregroundStyle(.primary)

            Text(item.oneLineSummary)
                .font(.caption)
                .foregroundStyle(.secondary)
                .lineLimit(2)

            Spacer(minLength: 0)

            HStack(spacing: 6) {
                FaviconBadge(urlString: item.faviconURLString, fallbackType: item.itemType, size: 18)
                Text(item.domain)
                    .font(.caption2)
                    .foregroundStyle(.tertiary)
                    .lineLimit(1)
            }
        }
        .padding(14)
        .frame(width: 236, height: 156, alignment: .topLeading)
        .background(
            RoundedRectangle(cornerRadius: 20, style: .continuous)
                .fill(
                    LinearGradient(
                        colors: [
                            item.itemType.tintColor.opacity(0.14),
                            Color(.secondarySystemGroupedBackground)
                        ],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                )
        )
        .overlay(
            RoundedRectangle(cornerRadius: 20, style: .continuous)
                .strokeBorder(item.itemType.tintColor.opacity(0.22), lineWidth: 0.9)
        )
    }
}
