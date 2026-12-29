import SwiftUI

struct ScalePressButtonStyle: ButtonStyle {
    var scale: CGFloat = 0.97

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? scale : 1.0)
            .opacity(configuration.isPressed ? 0.92 : 1.0)
            .animation(.spring(response: 0.22, dampingFraction: 0.72), value: configuration.isPressed)
    }
}

struct ShimmerModifier: ViewModifier {
    @State private var phase: CGFloat = -1

    func body(content: Content) -> some View {
        content
            .overlay {
                GeometryReader { geo in
                    LinearGradient(
                        colors: [.clear, Color.white.opacity(0.38), .clear],
                        startPoint: .leading,
                        endPoint: .trailing
                    )
                    .frame(width: geo.size.width * 0.7)
                    .offset(x: phase * geo.size.width * 1.4)
                }
                .clipped()
                .allowsHitTesting(false)
            }
            .onAppear {
                withAnimation(.linear(duration: 1.25).repeatForever(autoreverses: false)) {
                    phase = 1.2
                }
            }
    }
}

struct ShimmerSkeletonCard: View {
    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(spacing: 8) {
                Capsule().fill(Color.primary.opacity(0.08)).frame(width: 58, height: 22)
                Capsule().fill(Color.primary.opacity(0.06)).frame(width: 110, height: 14)
                Spacer()
            }
            RoundedRectangle(cornerRadius: 8).fill(Color.primary.opacity(0.09)).frame(height: 20)
            RoundedRectangle(cornerRadius: 8).fill(Color.primary.opacity(0.07)).frame(width: 240, height: 16)
            RoundedRectangle(cornerRadius: 8).fill(Color.primary.opacity(0.06)).frame(height: 54)
            HStack(spacing: 8) {
                Capsule().fill(Color.primary.opacity(0.06)).frame(width: 62, height: 22)
                Capsule().fill(Color.primary.opacity(0.06)).frame(width: 74, height: 22)
            }
        }
        .padding(18)
        .glassCard()
        .clipShape(RoundedRectangle(cornerRadius: MemoTokens.Radius.card, style: .continuous))
        .modifier(ShimmerModifier())
    }
}

struct ToastMessage: Identifiable, Equatable {
    let id = UUID()
    let text: String
    let icon: String
    let undoTitle: String?
    let onUndo: (() -> Void)?

    static func == (lhs: ToastMessage, rhs: ToastMessage) -> Bool {
        lhs.id == rhs.id
    }
}

@MainActor
final class ToastCenter: ObservableObject {
    @Published var current: ToastMessage?
    private var dismissTask: Task<Void, Never>?

    func show(_ text: String, icon: String = "checkmark.circle.fill", undoTitle: String? = nil, duration: Double = 3.2, onUndo: (() -> Void)? = nil) {
        dismissTask?.cancel()
        withAnimation(MemoTokens.Motion.snappy) {
            current = ToastMessage(text: text, icon: icon, undoTitle: undoTitle, onUndo: onUndo)
        }
        dismissTask = Task {
            try? await Task.sleep(for: .seconds(duration))
            if !Task.isCancelled {
                await MainActor.run {
                    withAnimation(MemoTokens.Motion.smooth) {
                        self.current = nil
                    }
                }
            }
        }
    }

    func dismiss() {
        dismissTask?.cancel()
        withAnimation(MemoTokens.Motion.snappy) {
            current = nil
        }
    }
}

struct ToastBannerView: View {
    let message: ToastMessage
    let theme: AppThemeColor
    let onDismiss: () -> Void

    var body: some View {
        HStack(spacing: 10) {
            Image(systemName: message.icon)
                .font(.system(size: 16, weight: .semibold))
                .foregroundStyle(theme.primary)

            Text(message.text)
                .font(.subheadline.weight(.medium))
                .foregroundStyle(.primary)
                .lineLimit(1)

            Spacer(minLength: 8)

            if let undoTitle = message.undoTitle, let onUndo = message.onUndo {
                Button {
                    Haptics.light()
                    onUndo()
                    onDismiss()
                } label: {
                    Text(undoTitle)
                        .font(.subheadline.weight(.bold))
                        .foregroundStyle(theme.primary)
                        .padding(.horizontal, 10)
                        .padding(.vertical, 5)
                        .background(Capsule().fill(theme.primary.opacity(0.14)))
                }
                .buttonStyle(.plain)
            }
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 12)
        .glassCard(cornerRadius: MemoTokens.Radius.pill, opacity: 0.78, liveMaterial: true)
        .padding(.horizontal, 18)
    }
}
