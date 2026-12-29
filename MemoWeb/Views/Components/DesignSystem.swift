import SwiftUI
import UIKit

enum Haptics {
    static func light() {
        UIImpactFeedbackGenerator(style: .light).impactOccurred()
    }

    static func medium() {
        UIImpactFeedbackGenerator(style: .medium).impactOccurred()
    }

    static func success() {
        UINotificationFeedbackGenerator().notificationOccurred(.success)
    }

    static func warning() {
        UINotificationFeedbackGenerator().notificationOccurred(.warning)
    }
}

struct GlassCardModifier: ViewModifier {
    var cornerRadius: CGFloat = 20

    func body(content: Content) -> some View {
        content
            .background(
                RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                    .fill(Color(.secondarySystemGroupedBackground))
            )
            .overlay(
                RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                    .strokeBorder(Color.primary.opacity(0.06), lineWidth: 0.8)
            )
            .shadow(color: Color.black.opacity(0.045), radius: 12, x: 0, y: 5)
    }
}

extension View {
    func memoCard(cornerRadius: CGFloat = 20) -> some View {
        modifier(GlassCardModifier(cornerRadius: cornerRadius))
    }
}

struct TypeBadge: View {
    let type: WebItemType
    var compact: Bool = false

    var body: some View {
        HStack(spacing: 4) {
            Image(systemName: type.systemImage)
                .font(.system(size: compact ? 9 : 10, weight: .semibold))
            Text(type.label)
                .font(.system(size: compact ? 10 : 11, weight: .semibold))
        }
        .foregroundStyle(type.tintColor)
        .padding(.horizontal, compact ? 7 : 9)
        .padding(.vertical, compact ? 3 : 4)
        .background(
            Capsule()
                .fill(type.tintColor.opacity(0.14))
        )
    }
}

struct FaviconBadge: View {
    let urlString: String?
    let fallbackType: WebItemType
    var size: CGFloat = 34

    var body: some View {
        ZStack {
            RoundedRectangle(cornerRadius: size * 0.28, style: .continuous)
                .fill(fallbackType.tintColor.opacity(0.12))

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
    }
}
