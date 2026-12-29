import SwiftUI

struct AmbientBackground: View {
    @Environment(\.colorScheme) private var colorScheme
    let theme: AppThemeColor

    var body: some View {
        ZStack {
            baseColor
                .ignoresSafeArea()

            // Top-left atmospheric orb
            Circle()
                .fill(theme.primary.opacity(colorScheme == .dark ? 0.24 : 0.14))
                .frame(width: 340, height: 340)
                .blur(radius: 72)
                .offset(x: -120, y: -280)

            // Top-right secondary glow
            Circle()
                .fill(theme.secondary.opacity(colorScheme == .dark ? 0.18 : 0.12))
                .frame(width: 280, height: 280)
                .blur(radius: 78)
                .offset(x: 150, y: -140)

            // Lower subtle tint
            Circle()
                .fill(theme.primary.opacity(colorScheme == .dark ? 0.12 : 0.06))
                .frame(width: 360, height: 360)
                .blur(radius: 90)
                .offset(x: 90, y: 340)
        }
        .ignoresSafeArea()
        .allowsHitTesting(false)
    }

    private var baseColor: Color {
        colorScheme == .dark
            ? Color(red: 0.055, green: 0.062, blue: 0.085)
            : Color(red: 0.958, green: 0.966, blue: 0.985)
    }
}

struct GlassSurfaceModifier: ViewModifier {
    @Environment(\.colorScheme) private var colorScheme
    var cornerRadius: CGFloat = MemoTokens.Radius.card
    var materialOpacity: Double = 0.72

    func body(content: Content) -> some View {
        content
            .background {
                RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                    .fill(.ultraThinMaterial)
                    .overlay {
                        RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                            .fill(
                                colorScheme == .dark
                                    ? Color.white.opacity(0.035)
                                    : Color.white.opacity(materialOpacity)
                            )
                    }
            }
            .overlay {
                RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                    .strokeBorder(
                        LinearGradient(
                            colors: [
                                Color.white.opacity(colorScheme == .dark ? 0.18 : 0.85),
                                Color.white.opacity(colorScheme == .dark ? 0.05 : 0.25),
                                Color.primary.opacity(colorScheme == .dark ? 0.08 : 0.04)
                            ],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        ),
                        lineWidth: 0.9
                    )
            }
            .shadow(
                color: Color.black.opacity(colorScheme == .dark ? 0.30 : 0.055),
                radius: 16,
                x: 0,
                y: 8
            )
    }
}

extension View {
    func glassCard(cornerRadius: CGFloat = MemoTokens.Radius.card, opacity: Double = 0.74) -> some View {
        modifier(GlassSurfaceModifier(cornerRadius: cornerRadius, materialOpacity: opacity))
    }
}
