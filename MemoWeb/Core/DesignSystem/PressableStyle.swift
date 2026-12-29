import SwiftUI

extension Notification.Name {
    static let memoToast = Notification.Name("com.memoweb.toast")
}

/// Modeled directly after LiLite's `AppToast.swift`:
/// Transient glass capsule sliding down from the top, non-blocking (`allowsHitTesting(false)`).
private struct MemoToastHost: ViewModifier {
    @State private var message: String?
    @State private var token = UUID()

    func body(content: Content) -> some View {
        content
            .overlay(alignment: .top) {
                if let message {
                    Label(message, systemImage: "checkmark.circle.fill")
                        .font(.subheadline.weight(.medium))
                        .symbolRenderingMode(.multicolor)
                        .padding(.horizontal, 16)
                        .padding(.vertical, 11)
                        .memoGlass(in: Capsule())
                        .padding(.top, 8)
                        .padding(.horizontal, 24)
                        .transition(.move(edge: .top).combined(with: .opacity))
                        .allowsHitTesting(false)
                        .accessibilityAddTraits(.isStaticText)
                }
            }
            .onReceive(NotificationCenter.default.publisher(for: .memoToast).receive(on: RunLoop.main)) { note in
                guard let text = note.object as? String, !text.isEmpty else { return }
                let current = UUID()
                token = current
                withAnimation(.snappy(duration: 0.35)) {
                    message = text
                }
                UIAccessibility.post(notification: .announcement, argument: text)
                Task { @MainActor in
                    try? await Task.sleep(for: .seconds(2.2))
                    if token == current {
                        withAnimation(.easeOut(duration: 0.28)) {
                            message = nil
                        }
                    }
                }
            }
    }
}

extension View {
    func memoToastHost() -> some View {
        modifier(MemoToastHost())
    }
}

enum AppToast {
    @MainActor
    static func show(_ text: String) {
        NotificationCenter.default.post(name: .memoToast, object: text)
    }
}

/// Kept as a lightweight bridge so existing views calling `toastCenter.show(...)` keep working cleanly.
@MainActor
final class ToastCenter: ObservableObject {
    func show(_ text: String, icon: String = "checkmark.circle.fill", undoTitle: String? = nil, duration: Double = 2.2, onUndo: (() -> Void)? = nil) {
        AppToast.show(text)
    }

    func dismiss() {}
}

struct ScalePressButtonStyle: ButtonStyle {
    var scale: CGFloat = 0.975

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? scale : 1.0)
            .opacity(configuration.isPressed ? 0.92 : 1.0)
            .animation(.snappy(duration: 0.2), value: configuration.isPressed)
    }
}

struct ShimmerModifier: ViewModifier {
    @State private var phase: CGFloat = -1

    func body(content: Content) -> some View {
        content
            .overlay {
                GeometryReader { geo in
                    LinearGradient(
                        colors: [.clear, Color.white.opacity(0.32), .clear],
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
                withAnimation(.linear(duration: 1.2).repeatForever(autoreverses: false)) {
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
        }
        .padding(16)
        .memoPlainCard()
        .clipShape(RoundedRectangle(cornerRadius: MemoGlass.cardRadius, style: .continuous))
        .modifier(ShimmerModifier())
    }
}
