import SwiftUI

// All iconography in the app is drawn here as custom Paths — no symbol fonts.

enum GlyphKind {
    // Category glyphs
    case clocks, porcelain, paintings, books, toys, silverware
    case cameras, radios, jewelry, furniture, scientific, curiosities
    // UI icons
    case gavel, shopfront, codex, rosette, sliders, gear, coin, paddle
    case star, chevronRight, check, cross, loupe, chart, lock
    case crack, sparkle, arrowUp, arrowDown, dash

    static func category(_ c: LotCategory) -> GlyphKind {
        switch c {
        case .clocks: return .clocks
        case .porcelain: return .porcelain
        case .paintings: return .paintings
        case .books: return .books
        case .toys: return .toys
        case .silverware: return .silverware
        case .cameras: return .cameras
        case .radios: return .radios
        case .jewelry: return .jewelry
        case .furniture: return .furniture
        case .scientific: return .scientific
        case .curiosities: return .curiosities
        }
    }
}

struct GlyphShape: Shape {
    let kind: GlyphKind

    func path(in rect: CGRect) -> Path {
        var p = Path()
        func pt(_ x: CGFloat, _ y: CGFloat) -> CGPoint {
            CGPoint(x: rect.minX + x * rect.width, y: rect.minY + y * rect.height)
        }
        func line(_ a: (CGFloat, CGFloat), _ b: (CGFloat, CGFloat)) {
            p.move(to: pt(a.0, a.1)); p.addLine(to: pt(b.0, b.1))
        }
        func circle(_ cx: CGFloat, _ cy: CGFloat, _ r: CGFloat) {
            p.addEllipse(in: CGRect(x: rect.minX + (cx - r) * rect.width,
                                    y: rect.minY + (cy - r) * rect.height,
                                    width: 2 * r * rect.width, height: 2 * r * rect.height))
        }
        func box(_ x: CGFloat, _ y: CGFloat, _ w: CGFloat, _ h: CGFloat) {
            p.addRect(CGRect(x: rect.minX + x * rect.width, y: rect.minY + y * rect.height,
                             width: w * rect.width, height: h * rect.height))
        }
        func poly(_ pts: [(CGFloat, CGFloat)], close: Bool = false) {
            guard let first = pts.first else { return }
            p.move(to: pt(first.0, first.1))
            for q in pts.dropFirst() { p.addLine(to: pt(q.0, q.1)) }
            if close { p.closeSubpath() }
        }

        switch kind {
        case .clocks:
            circle(0.5, 0.56, 0.3)
            circle(0.5, 0.14, 0.07)
            line((0.5, 0.21), (0.5, 0.26))
            line((0.5, 0.56), (0.5, 0.36))
            line((0.5, 0.56), (0.64, 0.62))
            line((0.3, 0.83), (0.22, 0.92))
            line((0.7, 0.83), (0.78, 0.92))
        case .porcelain:
            p.move(to: pt(0.38, 0.1))
            p.addLine(to: pt(0.62, 0.1))
            p.addLine(to: pt(0.57, 0.24))
            p.addQuadCurve(to: pt(0.6, 0.82), control: pt(0.88, 0.5))
            p.addLine(to: pt(0.68, 0.9))
            p.addLine(to: pt(0.32, 0.9))
            p.addLine(to: pt(0.4, 0.82))
            p.addQuadCurve(to: pt(0.43, 0.24), control: pt(0.12, 0.5))
            p.closeSubpath()
            p.move(to: pt(0.36, 0.45))
            p.addQuadCurve(to: pt(0.64, 0.45), control: pt(0.5, 0.53))
        case .paintings:
            box(0.1, 0.14, 0.8, 0.6)
            box(0.17, 0.21, 0.66, 0.46)
            poly([(0.22, 0.6), (0.38, 0.4), (0.5, 0.53), (0.65, 0.35), (0.78, 0.6)])
            circle(0.68, 0.29, 0.045)
            line((0.3, 0.74), (0.22, 0.92))
            line((0.7, 0.74), (0.78, 0.92))
        case .books:
            p.move(to: pt(0.5, 0.22))
            p.addQuadCurve(to: pt(0.12, 0.18), control: pt(0.3, 0.1))
            p.addLine(to: pt(0.12, 0.78))
            p.addQuadCurve(to: pt(0.5, 0.84), control: pt(0.3, 0.74))
            p.addQuadCurve(to: pt(0.88, 0.78), control: pt(0.7, 0.74))
            p.addLine(to: pt(0.88, 0.18))
            p.addQuadCurve(to: pt(0.5, 0.22), control: pt(0.7, 0.1))
            p.addLine(to: pt(0.5, 0.84))
            p.move(to: pt(0.2, 0.32))
            p.addQuadCurve(to: pt(0.42, 0.35), control: pt(0.31, 0.28))
            p.move(to: pt(0.58, 0.35))
            p.addQuadCurve(to: pt(0.8, 0.32), control: pt(0.69, 0.28))
            p.move(to: pt(0.2, 0.46))
            p.addQuadCurve(to: pt(0.42, 0.49), control: pt(0.31, 0.42))
            p.move(to: pt(0.58, 0.49))
            p.addQuadCurve(to: pt(0.8, 0.46), control: pt(0.69, 0.42))
        case .toys:
            circle(0.42, 0.58, 0.22)
            circle(0.7, 0.36, 0.12)
            line((0.78, 0.44), (0.86, 0.52))
            circle(0.15, 0.42, 0.07)
            line((0.2, 0.47), (0.28, 0.52))
            line((0.09, 0.36), (0.21, 0.48))
            circle(0.34, 0.86, 0.06)
            circle(0.58, 0.86, 0.06)
        case .silverware:
            line((0.5, 0.42), (0.5, 0.82))
            line((0.34, 0.9), (0.66, 0.9))
            line((0.34, 0.9), (0.5, 0.82))
            line((0.66, 0.9), (0.5, 0.82))
            p.move(to: pt(0.5, 0.55))
            p.addQuadCurve(to: pt(0.26, 0.36), control: pt(0.26, 0.55))
            p.move(to: pt(0.5, 0.55))
            p.addQuadCurve(to: pt(0.74, 0.36), control: pt(0.74, 0.55))
            line((0.5, 0.42), (0.5, 0.3))
            circle(0.26, 0.28, 0.05)
            circle(0.5, 0.22, 0.05)
            circle(0.74, 0.28, 0.05)
        case .cameras:
            box(0.12, 0.3, 0.76, 0.46)
            circle(0.5, 0.53, 0.16)
            circle(0.5, 0.53, 0.08)
            box(0.62, 0.2, 0.16, 0.1)
            line((0.2, 0.38), (0.3, 0.38))
        case .radios:
            p.move(to: pt(0.18, 0.88))
            p.addLine(to: pt(0.18, 0.45))
            p.addQuadCurve(to: pt(0.5, 0.12), control: pt(0.18, 0.14))
            p.addQuadCurve(to: pt(0.82, 0.45), control: pt(0.82, 0.14))
            p.addLine(to: pt(0.82, 0.88))
            p.closeSubpath()
            line((0.38, 0.28), (0.38, 0.5))
            line((0.5, 0.24), (0.5, 0.5))
            line((0.62, 0.28), (0.62, 0.5))
            circle(0.5, 0.68, 0.09)
            circle(0.3, 0.72, 0.045)
            circle(0.7, 0.72, 0.045)
        case .jewelry:
            poly([(0.3, 0.24), (0.7, 0.24), (0.86, 0.44), (0.5, 0.86), (0.14, 0.44)], close: true)
            line((0.14, 0.44), (0.86, 0.44))
            poly([(0.3, 0.24), (0.4, 0.44), (0.5, 0.86)])
            poly([(0.7, 0.24), (0.6, 0.44), (0.5, 0.86)])
        case .furniture:
            box(0.18, 0.22, 0.64, 0.56)
            line((0.18, 0.41), (0.82, 0.41))
            line((0.18, 0.6), (0.82, 0.6))
            circle(0.5, 0.315, 0.025)
            circle(0.5, 0.505, 0.025)
            circle(0.5, 0.69, 0.025)
            line((0.24, 0.78), (0.24, 0.88))
            line((0.76, 0.78), (0.76, 0.88))
        case .scientific:
            line((0.2, 0.62), (0.66, 0.18))
            line((0.28, 0.7), (0.74, 0.26))
            line((0.2, 0.62), (0.28, 0.7))
            line((0.66, 0.18), (0.74, 0.26))
            line((0.72, 0.12), (0.8, 0.2))
            line((0.42, 0.5), (0.3, 0.92))
            line((0.42, 0.5), (0.62, 0.92))
            line((0.42, 0.5), (0.44, 0.9))
        case .curiosities:
            p.move(to: pt(0.24, 0.7))
            p.addLine(to: pt(0.24, 0.42))
            p.addQuadCurve(to: pt(0.5, 0.12), control: pt(0.24, 0.14))
            p.addQuadCurve(to: pt(0.76, 0.42), control: pt(0.76, 0.14))
            p.addLine(to: pt(0.76, 0.7))
            line((0.16, 0.7), (0.84, 0.7))
            line((0.2, 0.8), (0.8, 0.8))
            line((0.16, 0.7), (0.2, 0.8))
            line((0.84, 0.7), (0.8, 0.8))
            line((0.5, 0.34), (0.5, 0.52))
            line((0.41, 0.43), (0.59, 0.43))
        case .gavel:
            poly([(0.16, 0.36), (0.36, 0.16), (0.52, 0.32), (0.32, 0.52)], close: true)
            line((0.44, 0.44), (0.72, 0.72))
            line((0.5, 0.38), (0.78, 0.66))
            line((0.72, 0.72), (0.78, 0.66))
            line((0.52, 0.88), (0.9, 0.88))
            line((0.58, 0.82), (0.84, 0.82))
        case .shopfront:
            poly([(0.14, 0.42), (0.2, 0.22), (0.8, 0.22), (0.86, 0.42)], close: true)
            line((0.36, 0.22), (0.34, 0.42))
            line((0.5, 0.22), (0.5, 0.42))
            line((0.64, 0.22), (0.66, 0.42))
            line((0.2, 0.42), (0.2, 0.86))
            line((0.8, 0.42), (0.8, 0.86))
            line((0.14, 0.86), (0.86, 0.86))
            box(0.44, 0.58, 0.16, 0.28)
            box(0.27, 0.55, 0.12, 0.14)
        case .codex:
            p.move(to: pt(0.5, 0.24))
            p.addQuadCurve(to: pt(0.14, 0.2), control: pt(0.32, 0.12))
            p.addLine(to: pt(0.14, 0.76))
            p.addQuadCurve(to: pt(0.5, 0.82), control: pt(0.32, 0.72))
            p.addQuadCurve(to: pt(0.86, 0.76), control: pt(0.68, 0.72))
            p.addLine(to: pt(0.86, 0.2))
            p.addQuadCurve(to: pt(0.5, 0.24), control: pt(0.68, 0.12))
            p.addLine(to: pt(0.5, 0.82))
        case .rosette:
            circle(0.5, 0.4, 0.2)
            circle(0.5, 0.4, 0.12)
            line((0.42, 0.58), (0.34, 0.88))
            line((0.34, 0.88), (0.44, 0.8))
            line((0.58, 0.58), (0.66, 0.88))
            line((0.66, 0.88), (0.56, 0.8))
        case .sliders:
            line((0.16, 0.3), (0.84, 0.3))
            line((0.16, 0.5), (0.84, 0.5))
            line((0.16, 0.7), (0.84, 0.7))
            circle(0.62, 0.3, 0.06)
            circle(0.34, 0.5, 0.06)
            circle(0.7, 0.7, 0.06)
        case .gear:
            circle(0.5, 0.5, 0.2)
            circle(0.5, 0.5, 0.07)
            for i in 0..<8 {
                let a = CGFloat(i) * .pi / 4
                let x1 = 0.5 + 0.24 * cos(a), y1 = 0.5 + 0.24 * sin(a)
                let x2 = 0.5 + 0.34 * cos(a), y2 = 0.5 + 0.34 * sin(a)
                line((x1, y1), (x2, y2))
            }
        case .coin:
            circle(0.5, 0.5, 0.32)
            circle(0.5, 0.5, 0.24)
            line((0.5, 0.36), (0.5, 0.64))
            line((0.42, 0.42), (0.58, 0.42))
            line((0.42, 0.58), (0.58, 0.58))
        case .paddle:
            circle(0.5, 0.36, 0.24)
            line((0.5, 0.6), (0.5, 0.9))
            line((0.42, 0.9), (0.58, 0.9))
            line((0.38, 0.36), (0.62, 0.36))
        case .star:
            var starPts: [(CGFloat, CGFloat)] = []
            for i in 0..<10 {
                let a = CGFloat(i) * .pi / 5 - .pi / 2
                let r: CGFloat = i % 2 == 0 ? 0.4 : 0.17
                starPts.append((0.5 + r * cos(a), 0.5 + r * sin(a)))
            }
            poly(starPts, close: true)
        case .chevronRight:
            poly([(0.36, 0.24), (0.66, 0.5), (0.36, 0.76)])
        case .check:
            poly([(0.2, 0.54), (0.42, 0.74), (0.8, 0.3)])
        case .cross:
            line((0.28, 0.28), (0.72, 0.72))
            line((0.72, 0.28), (0.28, 0.72))
        case .loupe:
            circle(0.44, 0.42, 0.24)
            line((0.6, 0.6), (0.84, 0.84))
        case .chart:
            line((0.14, 0.12), (0.14, 0.84))
            line((0.14, 0.84), (0.88, 0.84))
            poly([(0.2, 0.72), (0.4, 0.5), (0.56, 0.6), (0.82, 0.28)])
        case .lock:
            box(0.28, 0.46, 0.44, 0.36)
            p.move(to: pt(0.36, 0.46))
            p.addLine(to: pt(0.36, 0.34))
            p.addQuadCurve(to: pt(0.64, 0.34), control: pt(0.5, 0.16))
            p.addLine(to: pt(0.64, 0.46))
            circle(0.5, 0.62, 0.04)
        case .crack:
            poly([(0.22, 0.14), (0.44, 0.38), (0.36, 0.52), (0.6, 0.72), (0.54, 0.9)])
            poly([(0.44, 0.38), (0.62, 0.42)])
            poly([(0.6, 0.72), (0.76, 0.68)])
        case .sparkle:
            line((0.5, 0.2), (0.5, 0.8))
            line((0.2, 0.5), (0.8, 0.5))
            poly([(0.5, 0.32), (0.62, 0.5), (0.5, 0.68), (0.38, 0.5)], close: true)
        case .arrowUp:
            line((0.5, 0.78), (0.5, 0.24))
            poly([(0.3, 0.44), (0.5, 0.24), (0.7, 0.44)])
        case .arrowDown:
            line((0.5, 0.22), (0.5, 0.76))
            poly([(0.3, 0.56), (0.5, 0.76), (0.7, 0.56)])
        case .dash:
            line((0.28, 0.5), (0.72, 0.5))
        }
        return p
    }
}

/// A stroked glyph at a fixed size.
struct GlyphIcon: View {
    let kind: GlyphKind
    var size: CGFloat = 24
    var color: Color = Attic.ink
    var lineWidth: CGFloat = 1.6

    init(_ kind: GlyphKind, size: CGFloat = 24, color: Color = Attic.ink, lineWidth: CGFloat = 1.6) {
        self.kind = kind
        self.size = size
        self.color = color
        self.lineWidth = lineWidth
    }

    var body: some View {
        GlyphShape(kind: kind)
            .stroke(color, style: StrokeStyle(lineWidth: lineWidth, lineCap: .round, lineJoin: .round))
            .frame(width: size, height: size)
    }
}

/// Category illustration with condition & age overlays:
/// cracks when battered, a patina tint when old, brass framing when legendary.
struct LotGlyphView: View {
    let category: LotCategory
    var condition: Int = 100
    var era: Int = 1
    var legendary: Bool = false
    var size: CGFloat = 44

    var baseColor: Color {
        if legendary { return Attic.brass }
        return era >= 3 ? Attic.green : Attic.oak
    }

    var body: some View {
        ZStack {
            RoundedRectangle(cornerRadius: size * 0.18)
                .fill(Attic.cream)
            RoundedRectangle(cornerRadius: size * 0.18)
                .stroke(legendary ? Attic.brass : Attic.oak.opacity(0.4),
                        lineWidth: legendary ? 2 : 1)
            GlyphIcon(.category(category), size: size * 0.62, color: baseColor,
                      lineWidth: max(1.2, size * 0.035))
            if era >= 3 {
                RoundedRectangle(cornerRadius: size * 0.18)
                    .fill(Attic.green.opacity(0.08))
            }
            if condition < 50 {
                GlyphIcon(.crack, size: size * 0.8,
                          color: Attic.red.opacity(condition < 25 ? 0.75 : 0.45),
                          lineWidth: max(1.0, size * 0.022))
            }
            if legendary {
                GlyphIcon(.sparkle, size: size * 0.24, color: Attic.brass, lineWidth: 1.2)
                    .offset(x: size * 0.3, y: -size * 0.32)
            }
        }
        .frame(width: size, height: size)
    }
}

extension LotGlyphView {
    init(lot: Lot, size: CGFloat = 44) {
        self.init(category: lot.category, condition: lot.attrs.condition,
                  era: lot.attrs.era, legendary: lot.isLegendary, size: size)
    }
}
