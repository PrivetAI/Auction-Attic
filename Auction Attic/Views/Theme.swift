import SwiftUI
import AudioToolbox
import UIKit

// MARK: - Palette

extension Color {
    init(auaHex hex: UInt32) {
        self.init(
            red: Double((hex >> 16) & 0xFF) / 255.0,
            green: Double((hex >> 8) & 0xFF) / 255.0,
            blue: Double(hex & 0xFF) / 255.0
        )
    }
}

enum Attic {
    static let oak = Color(auaHex: 0x8C5A33)
    static let oakLight = Color(auaHex: 0xA9744A)
    static let cream = Color(auaHex: 0xF5EEDF)
    static let paper = Color(auaHex: 0xEDE3CC)
    static let green = Color(auaHex: 0x2F5240)
    static let brass = Color(auaHex: 0xC9A227)
    static let ink = Color(auaHex: 0x26201A)
    static let red = Color(auaHex: 0xA63A2E)
    static let inkSoft = Color(auaHex: 0x26201A).opacity(0.62)

    static func serif(_ size: CGFloat, bold: Bool = false) -> Font {
        Font.custom(bold ? "Georgia-Bold" : "Georgia", size: size)
    }
    static func mono(_ size: CGFloat, bold: Bool = false) -> Font {
        Font.custom(bold ? "Menlo-Bold" : "Menlo", size: size)
    }
}

// MARK: - Sound & haptics

enum FX {
    static func gavel(_ on: Bool) { if on { AudioServicesPlaySystemSound(1057) } }
    static func bid(_ on: Bool) { if on { AudioServicesPlaySystemSound(1104) } }
    static func win(_ on: Bool) { if on { AudioServicesPlaySystemSound(1025) } }
    static func cash(_ on: Bool) { if on { AudioServicesPlaySystemSound(1111) } }
    static func thump(_ on: Bool) {
        if on { UIImpactFeedbackGenerator(style: .medium).impactOccurred() }
    }
    static func lightTap(_ on: Bool) {
        if on { UIImpactFeedbackGenerator(style: .light).impactOccurred() }
    }
}

// MARK: - Shared components

struct AtticCard: ViewModifier {
    var padding: CGFloat = 14
    func body(content: Content) -> some View {
        content
            .padding(padding)
            .background(
                RoundedRectangle(cornerRadius: 10)
                    .fill(Attic.paper)
                    .overlay(
                        RoundedRectangle(cornerRadius: 10)
                            .stroke(Attic.oak.opacity(0.35), lineWidth: 1)
                    )
            )
    }
}

extension View {
    func atticCard(padding: CGFloat = 14) -> some View {
        modifier(AtticCard(padding: padding))
    }
}

struct AtticButtonStyle: ButtonStyle {
    var fill: Color = Attic.green
    var textColor: Color = Attic.cream
    var compact: Bool = false

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(Attic.serif(compact ? 14 : 17, bold: true))
            .foregroundColor(textColor)
            .padding(.vertical, compact ? 7 : 12)
            .padding(.horizontal, compact ? 12 : 18)
            .frame(maxWidth: compact ? nil : .infinity)
            .background(
                RoundedRectangle(cornerRadius: 8)
                    .fill(fill.opacity(configuration.isPressed ? 0.75 : 1.0))
            )
            .overlay(
                RoundedRectangle(cornerRadius: 8)
                    .stroke(Attic.ink.opacity(0.25), lineWidth: 1)
            )
            .scaleEffect(configuration.isPressed ? 0.98 : 1.0)
    }
}

struct SectionTitle: View {
    let text: String
    init(_ text: String) { self.text = text }
    var body: some View {
        HStack {
            Text(text)
                .font(Attic.serif(15, bold: true))
                .foregroundColor(Attic.green)
                .textCase(.uppercase)
            Rectangle().fill(Attic.oak.opacity(0.3)).frame(height: 1)
        }
    }
}

struct MoneyText: View {
    let value: Int
    var size: CGFloat = 16
    var color: Color = Attic.ink
    var bold: Bool = true
    var body: some View {
        Text(auaMoney(value))
            .font(Attic.mono(size, bold: bold))
            .foregroundColor(color)
    }
}

struct StatTile: View {
    let label: String
    let value: String
    var body: some View {
        VStack(spacing: 4) {
            Text(value)
                .font(Attic.mono(17, bold: true))
                .foregroundColor(Attic.ink)
                .lineLimit(1)
                .minimumScaleFactor(0.6)
            Text(label)
                .font(Attic.serif(11))
                .foregroundColor(Attic.inkSoft)
                .lineLimit(1)
                .minimumScaleFactor(0.7)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 10)
        .background(
            RoundedRectangle(cornerRadius: 8)
                .fill(Attic.cream)
                .overlay(RoundedRectangle(cornerRadius: 8).stroke(Attic.oak.opacity(0.3), lineWidth: 1))
        )
    }
}

/// Star rating (rarity) rendered with custom star glyphs.
struct RarityStars: View {
    let count: Int
    var size: CGFloat = 10
    var body: some View {
        HStack(spacing: 2) {
            ForEach(0..<5, id: \.self) { i in
                GlyphIcon(.star, size: size,
                          color: i < count ? Attic.brass : Attic.oak.opacity(0.25),
                          lineWidth: size * 0.16)
            }
        }
    }
}
