import SwiftUI

/// Direct port of LiLite's `NativeGlass` discipline:
/// Use system optical material on the controls layer, keeping media and reading surfaces plain.
enum MemoGlass {
    static var available: Bool {
        #if compiler(>=6.2)
        if #available(iOS 26, *) { return true }
        #endif
        return false
    }

    /// Corner radius for content cards (matches LiLite: 18pt).
    static let cardRadius: CGFloat = 18
    /// Corner radius for large grouped panels / sheets (matches LiLite: 26pt).
    static let panelRadius: CGFloat = 26
    /// Corner radius for thumbnails and small chips (matches LiLite: 10pt).
    static let thumbRadius: CGFloat = 10
}

private struct MemoGlassSurface<S: Shape>: ViewModifier {
    let shape: S
    let interactive: Bool
    let tint: Color?
    let fallback: AnyShapeStyle
    @Environment(\.accessibilityReduceTransparency) private var reduceTransparency

    @ViewBuilder
    func body(content: Content) -> some View {
        if reduceTransparency {
            content.background(.background, in: shape)
        } else {
            #if compiler(>=6.2)
            if #available(iOS 26, *) {
                content.glassEffect(.regular.tint(tint).interactive(interactive), in: shape)
            } else if let tint {
                content.background(tint, in: shape)
            } else {
                content.background(fallback, in: shape)
            }
            #else
            if let tint {
                content.background(tint, in: shape)
            } else {
                content.background(fallback, in: shape)
            }
            #endif
        }
    }
}

extension View {
    func memoGlass<S: Shape>(
        in shape: S,
        interactive: Bool = false,
        tint: Color? = nil,
        fallback: AnyShapeStyle = AnyShapeStyle(.regularMaterial)
    ) -> some View {
        modifier(MemoGlassSurface(shape: shape, interactive: interactive, tint: tint, fallback: fallback))
    }

    /// Plain, crisp card surface for reading/media lists (keeps GPU usage near zero).
    func memoPlainCard(cornerRadius: CGFloat = MemoGlass.cardRadius) -> some View {
        background(
            RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                .fill(Color(.secondarySystemGroupedBackground))
        )
        .overlay(
            RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                .strokeBorder(Color.primary.opacity(0.055), lineWidth: 0.6)
        )
    }

    /// Keep backward-compatibility helper for existing panels.
    func glassCard(cornerRadius: CGFloat = MemoGlass.cardRadius, opacity: Double = 0.88, liveMaterial: Bool = false) -> some View {
        Group {
            if liveMaterial {
                memoGlass(in: RoundedRectangle(cornerRadius: cornerRadius, style: .continuous), interactive: false)
            } else {
                memoPlainCard(cornerRadius: cornerRadius)
            }
        }
    }
}
