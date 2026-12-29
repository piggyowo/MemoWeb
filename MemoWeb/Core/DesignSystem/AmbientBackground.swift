import SwiftUI

/// Lightweight atmospheric background using pure RadialGradients (zero offscreen Gaussian blur cost).
struct AmbientBackground: View {
    @Environment(\.colorScheme) private var colorScheme
    let theme: AppThemeColor

    var body: some View {
        ZStack {
            baseColor

            RadialGradient(
                colors: [
                    theme.primary.opacity(colorScheme == .dark ? 0.24 : 0.14),
                    .clear
                ],
                center: .init(x: 0.12, y: 0.06),
                startRadius: 10,
                endRadius: 340
            )

            RadialGradient(
                colors: [
                    theme.secondary.opacity(colorScheme == .dark ? 0.18 : 0.12),
                    .clear
                ],
                center: .init(x: 0.92, y: 0.22),
                startRadius: 10,
                endRadius: 300
            )

            RadialGradient(
                colors: [
                    theme.primary.opacity(colorScheme == .dark ? 0.12 : 0.07),
                    .clear
                ],
                center: .init(x: 0.78, y: 0.92),
                startRadius: 10,
                endRadius: 340
            )
        }
        .ignoresSafeArea()
        .allowsHitTesting(false)
    }

    private var baseColor: Color {
        colorScheme == .dark
            ? Color(red: 0.055, green: 0.062, blue: 0.085)
            : Color(red: 0.955, green: 0.964, blue: 0.986)
    }
}

/// High-craft card surface: avoids stacking dozens of live backdrop blurs inside scrolling lists.
/// Use `liveMaterial: true` ONLY for floating chrome (tab bar, toast, floating pills).
struct GlassSurfaceModifier: ViewModifier {
    @Environment(\.colorScheme) private var colorScheme
    var cornerRadius: CGFloat = MemoTokens.Radius.card
    var materialOpacity: Double = 0.86
    var liveMaterial: Bool = false

    func body(content: Content) -> some View {
        content
            .background {
                if liveMaterial {
                    RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                        .fill(.ultraThinMaterial)
                        .overlay {
                            RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                                .fill(
                                    colorScheme == .dark
                                        ? Color.white.opacity(0.04)
                                        : Color.white.opacity(0.55)
                                )
                        }
                } else {
                    RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                        .fill(
                            colorScheme == .dark
                                ? Color(red: 0.11, green: 0.12, blue: 0.16).opacity(0.92)
                                : Color.white.opacity(materialOpacity)
                        )
                }
            }
            .overlay {
                RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                    .strokeBorder(
                        LinearGradient(
                            colors: [
                                Color.white.opacity(colorScheme == .dark ? 0.16 : 0.90),
                                Color.primary.opacity(colorScheme == .dark ? 0.06 : 0.045)
                            ],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        ),
                        lineWidth: 0.85
                    )
            }
            .shadow(
                color: Color.black.opacity(colorScheme == .dark ? 0.24 : 0.045),
                radius: liveMaterial ? 16 : 10,
                x: 0,
                y: liveMaterial ? 8 : 4
            )
    }
}

extension View {
    func glassCard(cornerRadius: CGFloat = MemoTokens.Radius.card, opacity: Double = 0.88, liveMaterial: Bool = false) -> some View {
        modifier(GlassSurfaceModifier(cornerRadius: cornerRadius, materialOpacity: opacity, liveMaterial: liveMaterial))
    }
}
