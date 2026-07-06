import SwiftUI

struct OnboardingView: View {
    @EnvironmentObject var store: AtticStore
    @State private var step = 0

    struct Page {
        let glyph: GlyphKind
        let title: String
        let text: String
    }

    let pages: [Page] = [
        Page(glyph: .loupe, title: "Inspect",
             text: "Every lot carries clues: maker's marks, date stamps, condition reports, provenance. A hairline crack is a discount; a celebrated atelier is a bidding war."),
        Page(glyph: .chart, title: "Estimate",
             text: "Before the sale, write down what you think each lot is truly worth. Land within 15% and the house pays you a Sharp Eye bonus — and you'll know exactly when to stop bidding."),
        Page(glyph: .paddle, title: "Bid",
             text: "At the rostrum you face four rivals with budgets, tastes and tells. On your turn: raise the paddle or hold. Hold twice and you're out of that lot."),
        Page(glyph: .gavel, title: "Win",
             text: "Going once, going twice… sold. Pay the hammer price plus the buyer's premium and the piece is yours. Snipe cheap, or fight for the legendary ones."),
        Page(glyph: .shopfront, title: "Sell",
             text: "Price your finds in the shopfront. Buyers call each day with offers — take the money or hold out. Profit builds reputation, and reputation opens the grand salerooms.")
    ]

    var body: some View {
        ZStack {
            Attic.cream.ignoresSafeArea()
            VStack(spacing: 20) {
                HStack {
                    Spacer()
                    Button("Skip") { finish() }
                        .font(Attic.serif(15, bold: true))
                        .foregroundColor(Attic.oak)
                        .padding()
                }
                Spacer()
                let page = pages[step]
                ZStack {
                    Circle()
                        .fill(Attic.paper)
                        .frame(width: 140, height: 140)
                    Circle()
                        .stroke(Attic.brass, lineWidth: 2)
                        .frame(width: 140, height: 140)
                    GlyphIcon(page.glyph, size: 72, color: Attic.green, lineWidth: 2.4)
                }
                Text("Step \(step + 1) of \(pages.count)")
                    .font(Attic.mono(11, bold: true))
                    .foregroundColor(Attic.inkSoft)
                Text(page.title)
                    .font(Attic.serif(30, bold: true))
                    .foregroundColor(Attic.ink)
                Text(page.text)
                    .font(Attic.serif(15))
                    .foregroundColor(Attic.inkSoft)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 32)
                    .fixedSize(horizontal: false, vertical: true)
                Spacer()
                HStack(spacing: 8) {
                    ForEach(0..<pages.count, id: \.self) { i in
                        Circle()
                            .fill(i == step ? Attic.brass : Attic.oak.opacity(0.3))
                            .frame(width: 8, height: 8)
                    }
                }
                Button(step == pages.count - 1 ? "Open the Doors" : "Next") {
                    if step == pages.count - 1 {
                        finish()
                    } else {
                        withAnimation(.easeInOut(duration: 0.25)) { step += 1 }
                        FX.lightTap(store.state.hapticsOn)
                    }
                }
                .buttonStyle(AtticButtonStyle(fill: step == pages.count - 1 ? Attic.red : Attic.green))
                .padding(.horizontal, 32)
                .padding(.bottom, 30)
            }
        }
    }

    func finish() {
        store.state.onboardingDone = true
        store.save()
        FX.gavel(store.state.soundOn)
    }
}
