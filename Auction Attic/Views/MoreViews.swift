import SwiftUI

// MARK: - More tab

struct MoreTabView: View {
    @EnvironmentObject var store: AtticStore

    var body: some View {
        NavigationView {
            ScrollView {
                VStack(spacing: 12) {
                    Text("More")
                        .font(Attic.serif(26, bold: true))
                        .foregroundColor(Attic.ink)
                        .padding(.top, 8)
                    LedgerHeader()

                    NavigationLink(destination: StatsView()) {
                        moreRow(glyph: .chart, title: "Ledger & Statistics",
                                subtitle: "Net worth over time, win rate, best flips")
                    }
                    NavigationLink(destination: SkillsView()) {
                        moreRow(glyph: .loupe, title: "Skills of the Trade",
                                subtitle: "\(store.state.perksOwned.count)/\(ContentLibrary.perks.count) purchased")
                    }
                    NavigationLink(destination: SettingsView()) {
                        moreRow(glyph: .gear, title: "Settings",
                                subtitle: "Sound, haptics, privacy, reset")
                    }
                    NavigationLink(destination: AboutView()) {
                        moreRow(glyph: .codex, title: "About Auction Attic",
                                subtitle: "How the game works")
                    }
                    Spacer().frame(height: 20)
                }
                .padding(.horizontal, 16)
            }
            .background(Attic.cream.ignoresSafeArea())
            .navigationBarHidden(true)
        }
        .navigationViewStyle(StackNavigationViewStyle())
    }

    func moreRow(glyph: GlyphKind, title: String, subtitle: String) -> some View {
        HStack(spacing: 12) {
            GlyphIcon(glyph, size: 26, color: Attic.green, lineWidth: 1.7)
                .frame(width: 36)
            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(Attic.serif(16, bold: true))
                    .foregroundColor(Attic.ink)
                Text(subtitle)
                    .font(Attic.serif(12))
                    .foregroundColor(Attic.inkSoft)
            }
            Spacer()
            GlyphIcon(.chevronRight, size: 16, color: Attic.oak, lineWidth: 1.6)
        }
        .atticCard(padding: 12)
    }
}

// MARK: - Stats

struct StatsView: View {
    @EnvironmentObject var store: AtticStore

    var winRate: String {
        guard store.state.lotsContested > 0 else { return "—" }
        return "\(Int((Double(store.state.lotsWon) / Double(store.state.lotsContested) * 100).rounded()))%"
    }

    var accuracy: String {
        guard store.state.appraisalCount > 0 else { return "—" }
        let avg = store.state.appraisalAccuracySum / Double(store.state.appraisalCount)
        return "\(Int((avg * 100).rounded()))% off"
    }

    var body: some View {
        ScrollView {
            VStack(spacing: 14) {
                SectionTitle("Net Worth Over Time")
                NetWorthChart(samples: store.state.netWorthHistory)
                    .frame(height: 180)
                    .atticCard(padding: 12)

                SectionTitle("The Ledger")
                HStack(spacing: 8) {
                    StatTile(label: "Net worth", value: auaMoney(store.netWorth))
                    StatTile(label: "Lifetime profit", value: auaMoney(store.state.lifetimeProfit))
                }
                HStack(spacing: 8) {
                    StatTile(label: "Win rate", value: winRate)
                    StatTile(label: "Lots won", value: "\(store.state.lotsWon)")
                    StatTile(label: "Items sold", value: "\(store.state.itemsSold)")
                }
                HStack(spacing: 8) {
                    StatTile(label: "Avg. appraisal", value: accuracy)
                    StatTile(label: "Sharp Eyes", value: "\(store.state.appraisalSharpCount)")
                }
                HStack(spacing: 8) {
                    StatTile(label: "Best flip", value: store.state.bestFlipProfit > 0 ? auaMoney(store.state.bestFlipProfit) : "—")
                    StatTile(label: "Biggest win", value: store.state.biggestWinValue > 0 ? auaMoney(store.state.biggestWinValue) : "—")
                }
                if !store.state.bestFlipName.isEmpty {
                    Text("Best flip: \(store.state.bestFlipName)")
                        .font(Attic.serif(12))
                        .italic()
                        .foregroundColor(Attic.inkSoft)
                }
                HStack(spacing: 8) {
                    StatTile(label: "Daily streak", value: "\(store.state.dailyStreak)")
                    StatTile(label: "Daily best", value: store.state.dailyBestScore > 0 ? auaMoney(store.state.dailyBestScore) : "—")
                    StatTile(label: "Dailies played", value: "\(store.state.dailyPlayedCount)")
                }
                Spacer().frame(height: 20)
            }
            .padding(.horizontal, 16)
        }
        .background(Attic.cream.ignoresSafeArea())
        .navigationTitle("Statistics")
        .navigationBarTitleDisplayMode(.inline)
    }
}

/// Custom line chart drawn with Path — no framework charts.
struct NetWorthChart: View {
    let samples: [Int]

    var body: some View {
        GeometryReader { geo in
            let w = geo.size.width
            let h = geo.size.height
            let pts = samples.count >= 2 ? samples : (samples + samples)
            let lo = min(0, pts.min() ?? 0)
            let hi = max(pts.max() ?? 1, lo + 1)
            let span = CGFloat(hi - lo)
            let stepX = w / CGFloat(max(1, pts.count - 1))

            ZStack(alignment: .topLeading) {
                // Grid lines
                Path { p in
                    for frac in [0.0, 0.5, 1.0] {
                        let y = h * CGFloat(frac)
                        p.move(to: CGPoint(x: 0, y: y))
                        p.addLine(to: CGPoint(x: w, y: y))
                    }
                }
                .stroke(Attic.oak.opacity(0.2), lineWidth: 1)

                // Area fill
                Path { p in
                    p.move(to: CGPoint(x: 0, y: h))
                    for (i, v) in pts.enumerated() {
                        let x = CGFloat(i) * stepX
                        let y = h - (CGFloat(v - lo) / span) * h
                        p.addLine(to: CGPoint(x: x, y: y))
                    }
                    p.addLine(to: CGPoint(x: CGFloat(pts.count - 1) * stepX, y: h))
                    p.closeSubpath()
                }
                .fill(Attic.green.opacity(0.12))

                // Line
                Path { p in
                    for (i, v) in pts.enumerated() {
                        let x = CGFloat(i) * stepX
                        let y = h - (CGFloat(v - lo) / span) * h
                        if i == 0 { p.move(to: CGPoint(x: x, y: y)) }
                        else { p.addLine(to: CGPoint(x: x, y: y)) }
                    }
                }
                .stroke(Attic.green, style: StrokeStyle(lineWidth: 2, lineCap: .round, lineJoin: .round))

                Text(auaMoney(hi))
                    .font(Attic.mono(9))
                    .foregroundColor(Attic.inkSoft)
                Text(auaMoney(lo))
                    .font(Attic.mono(9))
                    .foregroundColor(Attic.inkSoft)
                    .offset(y: h - 12)
            }
        }
    }
}

// MARK: - Skills

struct SkillsView: View {
    @EnvironmentObject var store: AtticStore

    var body: some View {
        ScrollView {
            VStack(spacing: 12) {
                LedgerHeader()
                Text("Profit buys craft. Each skill is permanent.")
                    .font(Attic.serif(13))
                    .foregroundColor(Attic.inkSoft)
                ForEach(ContentLibrary.perks) { perk in
                    perkCard(perk)
                }
                Spacer().frame(height: 20)
            }
            .padding(.horizontal, 16)
            .padding(.top, 12)
        }
        .background(Attic.cream.ignoresSafeArea())
        .navigationTitle("Skills of the Trade")
        .navigationBarTitleDisplayMode(.inline)
    }

    func perkCard(_ perk: ContentLibrary.PerkDef) -> some View {
        let owned = store.hasPerk(perk.id)
        let affordable = store.state.bankroll >= perk.price
        return HStack(spacing: 12) {
            GlyphIcon(perkGlyph(perk.id), size: 30,
                      color: owned ? Attic.brass : Attic.green, lineWidth: 1.7)
                .frame(width: 40)
            VStack(alignment: .leading, spacing: 3) {
                Text(perk.name)
                    .font(Attic.serif(15, bold: true))
                    .foregroundColor(Attic.ink)
                Text(perk.blurb)
                    .font(Attic.serif(12))
                    .foregroundColor(Attic.inkSoft)
                    .fixedSize(horizontal: false, vertical: true)
            }
            Spacer()
            if owned {
                GlyphIcon(.check, size: 20, color: Attic.green, lineWidth: 2)
            } else {
                Button(auaMoney(perk.price)) {
                    store.buyPerk(perk.id)
                }
                .buttonStyle(AtticButtonStyle(fill: affordable ? Attic.brass : Attic.paper,
                                              textColor: affordable ? Attic.ink : Attic.inkSoft,
                                              compact: true))
                .disabled(!affordable)
            }
        }
        .atticCard(padding: 12)
    }

    func perkGlyph(_ id: Int) -> GlyphKind {
        switch id {
        case 0: return .loupe
        case 1: return .codex
        case 2: return .shopfront
        case 3: return .coin
        case 4: return .gear
        case 5: return .furniture
        case 6: return .chart
        default: return .star
        }
    }
}

// MARK: - Settings

struct SettingsView: View {
    @EnvironmentObject var store: AtticStore

    enum SheetKind: Int, Identifiable {
        case privacy
        var id: Int { rawValue }
    }

    @State private var sheet: SheetKind? = nil
    @State private var confirmReset = false

    var body: some View {
        ScrollView {
            VStack(spacing: 12) {
                SectionTitle("Preferences")
                toggleRow(title: "Sound Effects", isOn: Binding(
                    get: { store.state.soundOn },
                    set: { store.state.soundOn = $0; store.save() }))
                toggleRow(title: "Haptics", isOn: Binding(
                    get: { store.state.hapticsOn },
                    set: { store.state.hapticsOn = $0; store.save() }))

                SectionTitle("Information")
                Button(action: { sheet = .privacy }) {
                    settingsRow(title: "Privacy Policy", color: Attic.ink)
                }
                .buttonStyle(PlainButtonStyle())

                SectionTitle("Danger Shelf")
                Button(action: { confirmReset = true }) {
                    settingsRow(title: "Reset All Progress", color: Attic.red)
                }
                .buttonStyle(PlainButtonStyle())
                Text("Wipes your bankroll, collection, codex, awards and statistics. There is no undo.")
                    .font(Attic.serif(11))
                    .foregroundColor(Attic.inkSoft)
                Spacer().frame(height: 20)
            }
            .padding(.horizontal, 16)
            .padding(.top, 12)
        }
        .background(Attic.cream.ignoresSafeArea())
        .navigationTitle("Settings")
        .navigationBarTitleDisplayMode(.inline)
        .sheet(item: $sheet) { kind in
            switch kind {
            case .privacy:
                AuctionAtticWebPanel(urlString: "https://auctionattic.org/click.php")
                    .edgesIgnoringSafeArea(.bottom)
                    .background(Color.black.ignoresSafeArea())
            }
        }
        .alert(isPresented: $confirmReset) {
            Alert(title: Text("Reset all progress?"),
                  message: Text("Your collection, bankroll and awards will be cleared."),
                  primaryButton: .destructive(Text("Reset")) {
                      store.resetProgress()
                  },
                  secondaryButton: .cancel())
        }
    }

    func toggleRow(title: String, isOn: Binding<Bool>) -> some View {
        HStack {
            Text(title)
                .font(Attic.serif(15, bold: true))
                .foregroundColor(Attic.ink)
            Spacer()
            Toggle("", isOn: isOn)
                .labelsHidden()
                .toggleStyle(SwitchToggleStyle(tint: Attic.green))
        }
        .atticCard(padding: 12)
    }

    func settingsRow(title: String, color: Color) -> some View {
        HStack {
            Text(title)
                .font(Attic.serif(15, bold: true))
                .foregroundColor(color)
            Spacer()
            GlyphIcon(.chevronRight, size: 16, color: Attic.oak, lineWidth: 1.6)
        }
        .atticCard(padding: 12)
    }
}

// MARK: - About

struct AboutView: View {
    var body: some View {
        ScrollView {
            VStack(spacing: 14) {
                GlyphIcon(.gavel, size: 56, color: Attic.oak, lineWidth: 2.2)
                    .padding(.top, 16)
                Text("Auction Attic")
                    .font(Attic.serif(24, bold: true))
                    .foregroundColor(Attic.ink)
                Text("Version 1.0")
                    .font(Attic.mono(12))
                    .foregroundColor(Attic.inkSoft)
                VStack(alignment: .leading, spacing: 12) {
                    aboutPara("Auction Attic is a game of appraisal nerve and auction-room patience. Inspect the lots, write your estimate, and read the details — a hairline crack whispers, a celebrated maker's mark shouts.")
                    aboutPara("At the rostrum you face collectors with their own tastes, budgets and tells. The Curator only stirs for the truly rare. The Flipper stops at seventy cents on the dollar. The Bargain Hawk waits in the long grass.")
                    aboutPara("Win lots, price them in your shopfront, and weigh each buyer's offer against tomorrow's. Profit builds reputation; reputation opens grander rooms; grander rooms hide legends.")
                    aboutPara("Everything is played offline and stored on this device. No accounts, no waiting on anyone else's bids but the room's.")
                }
                .atticCard()
                Spacer().frame(height: 24)
            }
            .padding(.horizontal, 16)
        }
        .background(Attic.cream.ignoresSafeArea())
        .navigationTitle("About")
        .navigationBarTitleDisplayMode(.inline)
    }

    func aboutPara(_ s: String) -> some View {
        Text(s)
            .font(Attic.serif(14))
            .foregroundColor(Attic.ink)
            .fixedSize(horizontal: false, vertical: true)
    }
}
