import SwiftUI

struct TypeBadge: View {
    let type: WebItemType
    var compact: Bool = false

    var body: some View {
        HStack(spacing: 4) {
            Image(systemName: type.systemImage)
                .font(.system(size: compact ? 9.5 : 10.5, weight: .semibold))
            Text(type.label)
                .font(.system(size: compact ? 10.5 : 11.5, weight: .semibold))
        }
        .foregroundStyle(type.tintColor)
        .padding(.horizontal, compact ? 8 : 10)
        .padding(.vertical, compact ? 3.5 : 4.5)
        .background(
            Capsule()
                .fill(type.tintColor.opacity(0.14))
        )
    }
}

struct FaviconBadge: View {
    let urlString: String?
    let fallbackType: WebItemType
    var size: CGFloat = 38

    var body: some View {
        ZStack {
            RoundedRectangle(cornerRadius: size * 0.28, style: .continuous)
                .fill(fallbackType.tintColor.opacity(0.13))

            if let urlString, let url = URL(string: urlString) {
                AsyncImage(url: url) { phase in
                    switch phase {
                    case .success(let image):
                        image
                            .resizable()
                            .scaledToFit()
                            .padding(size * 0.16)
                    default:
                        Image(systemName: fallbackType.systemImage)
                            .font(.system(size: size * 0.42, weight: .semibold))
                            .foregroundStyle(fallbackType.tintColor)
                    }
                }
            } else {
                Image(systemName: fallbackType.systemImage)
                    .font(.system(size: size * 0.42, weight: .semibold))
                    .foregroundStyle(fallbackType.tintColor)
            }
        }
        .frame(width: size, height: size)
        .clipShape(RoundedRectangle(cornerRadius: size * 0.28, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: size * 0.28, style: .continuous)
                .strokeBorder(Color.primary.opacity(0.06), lineWidth: 0.6)
        )
    }
}

struct TagPill: View {
    let title: String
    var tint: Color = .secondary

    var body: some View {
        Text("#\(title)")
            .font(.system(size: 11.5, weight: .medium))
            .foregroundStyle(tint)
            .padding(.horizontal, 9)
            .padding(.vertical, 4)
            .background(Capsule().fill(tint.opacity(0.10)))
    }
}
