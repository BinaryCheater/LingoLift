import SwiftUI
import AppKit

enum LingoLiftStyle {
    static let sidebarWidth: CGFloat = 188
    static let panelCornerRadius: CGFloat = 8
    static let compactCornerRadius: CGFloat = 8

    static var windowBackground: Color {
        Color(nsColor: dynamicColor(
            light: NSColor(calibratedRed: 0.977, green: 0.978, blue: 0.982, alpha: 1),
            dark: NSColor(calibratedWhite: 0.085, alpha: 1)
        ))
    }

    static var panelBackground: Color {
        Color(nsColor: dynamicColor(
            light: .white,
            dark: NSColor(calibratedWhite: 0.125, alpha: 1)
        ))
    }

    static var controlBackground: Color {
        Color(nsColor: dynamicColor(
            light: NSColor(calibratedWhite: 0.953, alpha: 1),
            dark: NSColor(calibratedWhite: 0.19, alpha: 1)
        ))
    }

    static var subtleBorder: Color {
        Color(nsColor: dynamicColor(
            light: NSColor.black.withAlphaComponent(0.065),
            dark: NSColor.white.withAlphaComponent(0.085)
        ))
    }

    static var hoverBorder: Color {
        Color(nsColor: dynamicColor(
            light: NSColor.black.withAlphaComponent(0.13),
            dark: NSColor.white.withAlphaComponent(0.15)
        ))
    }

    static func dynamicColor(light: NSColor, dark: NSColor) -> NSColor {
        NSColor(name: nil) { appearance in
            appearance.bestMatch(from: [.darkAqua, .aqua]) == .darkAqua ? dark : light
        }
    }
}

struct LingoPanelSurface: ViewModifier {
    var cornerRadius: CGFloat = LingoLiftStyle.panelCornerRadius

    func body(content: Content) -> some View {
        content
            .background(
                RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                    .fill(LingoLiftStyle.panelBackground)
            )
            .overlay(
                RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                    .strokeBorder(LingoLiftStyle.subtleBorder, lineWidth: 1)
            )
    }
}

struct LingoFieldSurface: ViewModifier {
    @State private var isHovered = false

    func body(content: Content) -> some View {
        content
            .padding(.horizontal, 10)
            .frame(minHeight: 34)
            .background(
                RoundedRectangle(cornerRadius: LingoLiftStyle.compactCornerRadius, style: .continuous)
                    .fill(LingoLiftStyle.controlBackground)
            )
            .overlay(
                RoundedRectangle(cornerRadius: LingoLiftStyle.compactCornerRadius, style: .continuous)
                    .strokeBorder(isHovered ? LingoLiftStyle.hoverBorder : LingoLiftStyle.subtleBorder, lineWidth: 1)
            )
            .contentShape(RoundedRectangle(cornerRadius: LingoLiftStyle.compactCornerRadius, style: .continuous))
            .onHover { isHovered = $0 }
    }
}

struct LingoSidebarButtonStyle: ButtonStyle {
    var isSelected: Bool

    func makeBody(configuration: Configuration) -> some View {
        LingoSidebarButtonBody(configuration: configuration, isSelected: isSelected)
    }
}

private struct LingoSidebarButtonBody: View {
    let configuration: LingoSidebarButtonStyle.Configuration
    let isSelected: Bool
    @State private var isHovered = false

    var body: some View {
        configuration.label
            .font(.system(size: 13, weight: .medium))
            .foregroundStyle(foreground)
            .padding(.horizontal, 12)
            .frame(maxWidth: .infinity, alignment: .leading)
            .frame(height: 36)
            .background(
                RoundedRectangle(cornerRadius: 9, style: .continuous)
                    .fill(background)
            )
            .contentShape(Rectangle())
            .onHover { isHovered = $0 }
    }

    private var background: Color {
        if configuration.isPressed {
            return LingoLiftStyle.controlBackground.opacity(0.78)
        }
        if isSelected {
            return Color.accentColor
        }
        if isHovered {
            return LingoLiftStyle.controlBackground
        }
        return .clear
    }

    private var foreground: Color {
        if isSelected {
            return .white
        }
        return .primary.opacity(configuration.isPressed ? 0.72 : 0.92)
    }
}

struct LingoPillButtonStyle: ButtonStyle {
    enum Tone {
        case neutral
        case primary
        case destructive
    }

    var tone: Tone = .neutral
    var height: CGFloat = 32

    func makeBody(configuration: Configuration) -> some View {
        LingoPillButtonBody(configuration: configuration, tone: tone, height: height)
    }
}

struct LingoSegmentButtonStyle: ButtonStyle {
    var isSelected: Bool

    func makeBody(configuration: Configuration) -> some View {
        LingoSegmentButtonBody(configuration: configuration, isSelected: isSelected)
    }
}

private struct LingoSegmentButtonBody: View {
    let configuration: LingoSegmentButtonStyle.Configuration
    let isSelected: Bool
    @State private var isHovered = false

    var body: some View {
        configuration.label
            .font(.system(size: 12, weight: .semibold))
            .foregroundStyle(foreground)
            .padding(.horizontal, 11)
            .frame(height: 32)
            .background(
                RoundedRectangle(cornerRadius: 7, style: .continuous)
                    .fill(background)
            )
            .contentShape(RoundedRectangle(cornerRadius: 7, style: .continuous))
            .opacity(configuration.isPressed ? 0.90 : 1)
            .onHover { isHovered = $0 }
    }

    private var foreground: Color {
        isSelected ? .white : .primary.opacity(configuration.isPressed ? 0.70 : 0.90)
    }

    private var background: Color {
        if isSelected {
            return Color.accentColor
        }
        if isHovered || configuration.isPressed {
            return LingoLiftStyle.controlBackground
        }
        return .clear
    }
}

private struct LingoPillButtonBody: View {
    let configuration: LingoPillButtonStyle.Configuration
    let tone: LingoPillButtonStyle.Tone
    let height: CGFloat
    @State private var isHovered = false

    var body: some View {
        configuration.label
            .font(.system(size: 12, weight: .semibold))
            .foregroundStyle(foreground.opacity(configuration.isPressed ? 0.78 : 0.96))
            .padding(.horizontal, 12)
            .frame(height: height)
            .background(
                RoundedRectangle(cornerRadius: 9, style: .continuous)
                    .fill(fill)
            )
            .overlay(
                RoundedRectangle(cornerRadius: 9, style: .continuous)
                    .strokeBorder(stroke, lineWidth: 1)
            )
            .contentShape(RoundedRectangle(cornerRadius: 9, style: .continuous))
            .opacity(configuration.isPressed ? 0.92 : 1)
            .onHover { isHovered = $0 }
    }

    private var foreground: Color {
        switch tone {
        case .primary: .white
        case .destructive: .red
        case .neutral: .primary
        }
    }

    private var fill: Color {
        switch tone {
        case .primary:
            return Color.accentColor.opacity(configuration.isPressed ? 0.82 : 0.96)
        case .destructive:
            return Color.red.opacity(configuration.isPressed ? 0.16 : isHovered ? 0.13 : 0.09)
        case .neutral:
            return isHovered ? LingoLiftStyle.controlBackground : LingoLiftStyle.controlBackground.opacity(0.72)
        }
    }

    private var stroke: Color {
        switch tone {
        case .primary:
            return Color.accentColor.opacity(0.30)
        case .destructive:
            return Color.red.opacity(isHovered ? 0.30 : 0.18)
        case .neutral:
            return isHovered ? LingoLiftStyle.hoverBorder : LingoLiftStyle.subtleBorder
        }
    }
}

struct LingoSectionHeader: View {
    var title: String
    var subtitle: String?

    var body: some View {
        VStack(alignment: .leading, spacing: 5) {
            Text(title)
                .font(.title3.weight(.semibold))
            if let subtitle {
                Text(subtitle)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

struct LingoStatusBadge: View {
    var title: String
    var systemImage: String
    var tint: Color

    var body: some View {
        HStack(spacing: 5) {
            Image(systemName: systemImage)
                .font(.system(size: 11, weight: .semibold))
            Text(title)
                .font(.system(size: 11, weight: .semibold))
        }
        .foregroundStyle(tint)
        .padding(.horizontal, 8)
        .frame(height: 24)
        .background(
            Capsule(style: .continuous)
                .fill(tint.opacity(0.12))
        )
    }
}

extension View {
    func lingoPanel(cornerRadius: CGFloat = LingoLiftStyle.panelCornerRadius) -> some View {
        modifier(LingoPanelSurface(cornerRadius: cornerRadius))
    }

    func lingoField() -> some View {
        modifier(LingoFieldSurface())
    }
}
