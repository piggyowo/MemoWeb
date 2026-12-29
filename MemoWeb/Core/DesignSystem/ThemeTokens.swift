import SwiftUI
import UIKit

enum MemoTokens {
    enum Radius {
        static let card: CGFloat = 18
        static let panel: CGFloat = 26
        static let thumb: CGFloat = 10
        static let inner: CGFloat = 14
        static let pill: CGFloat = 999
        static let tabBar: CGFloat = 32
    }

    enum Space {
        static let xs: CGFloat = 6
        static let sm: CGFloat = 10
        static let md: CGFloat = 16
        static let lg: CGFloat = 22
        static let xl: CGFloat = 28
        static let tabBarBottomInset: CGFloat = 28
    }

    enum Motion {
        static let snappy = Animation.spring(response: 0.28, dampingFraction: 0.78)
        static let smooth = Animation.spring(response: 0.38, dampingFraction: 0.84)
        static let gentle = Animation.spring(response: 0.50, dampingFraction: 0.88)
    }
}

enum AppThemeColor: String, CaseIterable, Identifiable {
    case ocean
    case indigo
    case mint
    case amber
    case graphite

    var id: String { rawValue }

    var label: String {
        switch self {
        case .ocean: return "晴空海浪"
        case .indigo: return "暮光紫雾"
        case .mint: return "森林薄荷"
        case .amber: return "琥珀暖阳"
        case .graphite: return "极简石墨"
        }
    }

    var primary: Color {
        switch self {
        case .ocean: return Color(red: 0.21, green: 0.49, blue: 0.96)
        case .indigo: return Color(red: 0.45, green: 0.36, blue: 0.95)
        case .mint: return Color(red: 0.07, green: 0.65, blue: 0.52)
        case .amber: return Color(red: 0.92, green: 0.52, blue: 0.14)
        case .graphite: return Color(red: 0.28, green: 0.32, blue: 0.40)
        }
    }

    var secondary: Color {
        switch self {
        case .ocean: return Color(red: 0.28, green: 0.74, blue: 0.96)
        case .indigo: return Color(red: 0.80, green: 0.42, blue: 0.92)
        case .mint: return Color(red: 0.26, green: 0.82, blue: 0.70)
        case .amber: return Color(red: 0.96, green: 0.34, blue: 0.42)
        case .graphite: return Color(red: 0.48, green: 0.56, blue: 0.68)
        }
    }

    var gradient: LinearGradient {
        LinearGradient(colors: [primary, secondary], startPoint: .topLeading, endPoint: .bottomTrailing)
    }
}

enum AppearanceMode: String, CaseIterable, Identifiable {
    case system
    case light
    case dark

    var id: String { rawValue }

    var label: String {
        switch self {
        case .system: return "跟随系统"
        case .light: return "浅色"
        case .dark: return "深色"
        }
    }

    var colorScheme: ColorScheme? {
        switch self {
        case .system: return nil
        case .light: return .light
        case .dark: return .dark
        }
    }
}

enum Haptics {
    static func light() {
        UIImpactFeedbackGenerator(style: .light).impactOccurred()
    }

    static func medium() {
        UIImpactFeedbackGenerator(style: .medium).impactOccurred()
    }

    static func soft() {
        UIImpactFeedbackGenerator(style: .soft).impactOccurred()
    }

    static func success() {
        UINotificationFeedbackGenerator().notificationOccurred(.success)
    }

    static func warning() {
        UINotificationFeedbackGenerator().notificationOccurred(.warning)
    }
}
