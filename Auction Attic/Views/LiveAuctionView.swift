import SwiftUI

// MARK: - Session driving one auction day

final class AuctionDaySession: ObservableObject {

    enum Stage {
        case idle
        case bidding
        case lotResult(LotResult)
        case summary(DaySummary)
    }

    @Published var stage: Stage = .idle
    @Published var engine: LotAuctionEngine?
    @Published var pulse: Int = 0   // bumps to refresh derived engine UI

    private weak var store: AtticStore?
    private var timer: Timer?
    private var lastEventId: Int = 0

    func attach(_ store: AtticStore) {
        guard self.store == nil else { return }
        self.store = store
        advanceToCurrentLot()
    }

    var day: ActiveDay? { store?.state.activeDay }

    func advanceToCurrentLot() {
        guard let store = store else { return }
        guard let day = store.state.activeDay, let venue = store.activeVenue else {
            stage = .idle
            return
        }
        if day.lotIndex >= day.lots.count {
            finishDay()
            return
        }
        let lot = day.lots[day.lotIndex]
        let personas = day.aiPersonas.compactMap { AIPersona(rawValue: $0) }
        let e = LotAuctionEngine(lot: lot, personas: personas, names: day.aiNames,
                                 budgets: day.aiBudgets,
                                 favoriteCategories: day.favoriteCategories,
                                 playerWonLast: day.playerWonLast,
                                 premiumRate: store.premiumRate(for: venue),
                                 playerBankroll: store.state.bankroll,
                                 seed: auaMixSeed([day.seed, UInt64(day.lotIndex), 0xB1D]))
        lastEventId = e.events.last?.id ?? 0
        engine = e
        stage = .bidding
        startTimer()
    }

    func startTimer() {
        stopTimer()
        timer = Timer.scheduledTimer(withTimeInterval: 1.2, repeats: true) { [weak self] _ in
            self?.step()
        }
    }

    func stopTimer() {
        timer?.invalidate()
        timer = nil
    }

    private func step() {
        guard let e = engine, case .bidding = stage else { return }
        if e.isFinished {
            settleLot()
            return
        }
        // Advance until something visible happens (a new event), the engine
        // waits on the player, or the lot ends. Bounded for safety.
        var hops = 0
        let startCount = e.events.last?.id ?? 0
        while hops < 16 && !e.isFinished && !e.awaitingPlayer {
            e.tick()
            hops += 1
            if (e.events.last?.id ?? 0) != startCount { break }
        }
        if let last = e.events.last, last.id != lastEventId {
            lastEventId = last.id
            if let store = store {
                if last.actor >= 0 { FX.bid(store.state.soundOn) }
                if e.isFinished { FX.gavel(store.state.soundOn); FX.thump(store.state.hapticsOn) }
            }
        }
        pulse += 1
        if e.isFinished {
            // Give the sold line a beat on screen before the interstitial.
            DispatchQueue.main.asyncAfter(deadline: .now() + 1.0) { [weak self] in
                self?.settleLot()
            }
            stopTimer()
        }
    }

    private func settleLot() {
        guard let e = engine, e.isFinished, let store = store else { return }
        if case .lotResult = stage { return }
        stopTimer()
        let result = store.applyLotResult(engine: e)
        if e.soldToPlayer { FX.win(store.state.soundOn) }
        stage = .lotResult(result)
        pulse += 1
    }

    func playerBid() {
        guard let e = engine, let store = store, case .bidding = stage else { return }
        if e.playerBid() {
            lastEventId = e.events.last?.id ?? lastEventId
            FX.bid(store.state.soundOn)
            FX.lightTap(store.state.hapticsOn)
            pulse += 1
        }
    }

    func playerHold() {
        guard let e = engine, case .bidding = stage else { return }
        e.playerHold()
        if e.isFinished {
            stopTimer()
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.8) { [weak self] in
                self?.settleLot()
            }
        }
        pulse += 1
    }

    func nextLot() {
        advanceToCurrentLot()
    }

    func finishDay() {
        guard let store = store else { return }
        stopTimer()
        let summary = store.completeDay()
        stage = .summary(summary)
    }
}

// MARK: - Live auction screen

struct LiveAuctionView: View {
    @EnvironmentObject var store: AtticStore
    @Environment(\.presentationMode) var presentationMode
    @StateObject private var session = AuctionDaySession()

    var body: some View {
        ZStack {
            Attic.cream.ignoresSafeArea()
            switch session.stage {
            case .idle:
                Text("Preparing the rostrum…")
                    .font(Attic.serif(16))
                    .foregroundColor(Attic.inkSoft)
            case .bidding:
                biddingBody
            case .lotResult(let result):
                LotResultCard(result: result, session: session)
            case .summary(let summary):
                DaySummaryView(summary: summary) {
                    presentationMode.wrappedValue.dismiss()
                }
            }
        }
        .onAppear { session.attach(store) }
        .onDisappear { session.stopTimer() }
    }

    // MARK: Bidding UI

    @ViewBuilder
    var biddingBody: some View {
        if let e = session.engine, let day = session.day {
            ScrollView {
                VStack(spacing: 12) {
                    HStack {
                        Text("Lot \(day.lotIndex + 1) of \(day.lots.count)")
                            .font(Attic.mono(12, bold: true))
                            .foregroundColor(Attic.inkSoft)
                        Spacer()
                        HStack(spacing: 4) {
                            GlyphIcon(.coin, size: 14, color: Attic.brass, lineWidth: 1.3)
                            MoneyText(value: store.state.bankroll, size: 13)
                        }
                    }
                    .padding(.top, 8)

                    HStack(spacing: 12) {
                        LotGlyphView(lot: e.lot, size: 54)
                        VStack(alignment: .leading, spacing: 2) {
                            Text(e.lot.name)
                                .font(Attic.serif(17, bold: true))
                                .foregroundColor(Attic.ink)
                                .lineLimit(2)
                            if let est = day.estimates[e.lot.id] {
                                HStack(spacing: 4) {
                                    Text("Your estimate:")
                                        .font(Attic.serif(11))
                                        .foregroundColor(Attic.inkSoft)
                                    MoneyText(value: est, size: 11, color: Attic.green)
                                }
                            }
                        }
                        Spacer()
                    }
                    .atticCard(padding: 10)

                    // Rostrum status
                    VStack(spacing: 6) {
                        Text(phaseLine(e))
                            .font(Attic.serif(15, bold: true))
                            .foregroundColor(phaseColor(e))
                        HStack(alignment: .firstTextBaseline, spacing: 8) {
                            Text(e.leader == -2 ? "Asking" : "Current bid")
                                .font(Attic.serif(13))
                                .foregroundColor(Attic.inkSoft)
                            MoneyText(value: e.leader == -2 ? e.askPrice : e.currentBid,
                                      size: 30, color: Attic.ink)
                        }
                        if e.leader != -2 {
                            Text(e.leader == -1 ? "You hold the lead" : "\(e.ais[max(0, e.leader)].name) holds the lead")
                                .font(Attic.serif(13, bold: true))
                                .foregroundColor(e.leader == -1 ? Attic.green : Attic.red)
                        }
                    }
                    .frame(maxWidth: .infinity)
                    .atticCard()

                    // Rival bidders
                    HStack(spacing: 8) {
                        ForEach(e.ais.indices, id: \.self) { i in
                            bidderTile(e, i)
                        }
                    }

                    // Event feed
                    VStack(alignment: .leading, spacing: 4) {
                        ForEach(e.events.suffix(5)) { ev in
                            Text(ev.text)
                                .font(Attic.serif(12, bold: ev.actor == -2))
                                .foregroundColor(ev.actor == -1 ? Attic.green : (ev.actor == -2 ? Attic.oak : Attic.ink))
                                .frame(maxWidth: .infinity, alignment: .leading)
                        }
                    }
                    .atticCard(padding: 10)

                    controls(e)
                        .padding(.bottom, 24)
                }
                .padding(.horizontal, 16)
            }
        }
    }

    func phaseLine(_ e: LotAuctionEngine) -> String {
        switch e.phase {
        case .goingOnce: return "GOING ONCE…"
        case .goingTwice: return "GOING TWICE…"
        case .sold: return e.soldToPlayer ? "SOLD — TO YOU" : "SOLD"
        case .passed: return "PASSED"
        case .running: return e.awaitingPlayer ? "The auctioneer looks at you." : "Paddles in the air…"
        }
    }

    func phaseColor(_ e: LotAuctionEngine) -> Color {
        switch e.phase {
        case .goingOnce, .goingTwice: return Attic.red
        case .sold: return Attic.green
        case .passed: return Attic.inkSoft
        case .running: return e.awaitingPlayer ? Attic.brass : Attic.inkSoft
        }
    }

    func bidderTile(_ e: LotAuctionEngine, _ i: Int) -> some View {
        let ai = e.ais[i]
        return VStack(spacing: 3) {
            GlyphIcon(.paddle, size: 22,
                      color: ai.paddleRaised ? Attic.red : (ai.active ? Attic.oak : Attic.oak.opacity(0.25)),
                      lineWidth: ai.paddleRaised ? 2.0 : 1.4)
                .offset(y: ai.paddleRaised ? -4 : 0)
                .animation(.spring(response: 0.3, dampingFraction: 0.6), value: ai.paddleRaised)
            Text(ai.name)
                .font(Attic.serif(9, bold: true))
                .foregroundColor(ai.active ? Attic.ink : Attic.inkSoft)
                .lineLimit(1)
                .minimumScaleFactor(0.7)
            Text(ai.persona.title)
                .font(Attic.serif(8))
                .foregroundColor(Attic.inkSoft)
                .lineLimit(1)
                .minimumScaleFactor(0.6)
            if store.hasPerk(1) {
                Text(e.tell(for: i))
                    .font(Attic.serif(8))
                    .italic()
                    .foregroundColor(Attic.green)
                    .lineLimit(2)
                    .multilineTextAlignment(.center)
                    .minimumScaleFactor(0.7)
            }
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 6)
        .padding(.horizontal, 2)
        .background(
            RoundedRectangle(cornerRadius: 8)
                .fill(Attic.paper)
                .overlay(RoundedRectangle(cornerRadius: 8)
                    .stroke(ai.paddleRaised ? Attic.red.opacity(0.6) : Attic.oak.opacity(0.3), lineWidth: 1))
        )
    }

    @ViewBuilder
    func controls(_ e: LotAuctionEngine) -> some View {
        if e.isFinished {
            Text(e.soldToPlayer ? "The gavel falls your way." : "The gavel falls.")
                .font(Attic.serif(14))
                .foregroundColor(Attic.inkSoft)
        } else if !e.playerActive {
            Text("You're out of this one. The room bids on…")
                .font(Attic.serif(14))
                .foregroundColor(Attic.inkSoft)
        } else if e.leader == -1 {
            Text("You hold the high bid.")
                .font(Attic.serif(14, bold: true))
                .foregroundColor(Attic.green)
        } else {
            let canAct = e.awaitingPlayer || e.phase == .goingOnce || e.phase == .goingTwice
            VStack(spacing: 8) {
                HStack(spacing: 10) {
                    Button(action: { session.playerBid() }) {
                        VStack(spacing: 2) {
                            Text("BID")
                            MoneyText(value: e.askPrice, size: 14, color: Attic.cream)
                        }
                    }
                    .buttonStyle(AtticButtonStyle(fill: Attic.red))
                    .disabled(!canAct || !e.playerCanAffordAsk)
                    .opacity(canAct && e.playerCanAffordAsk ? 1 : 0.45)

                    Button(action: { session.playerHold() }) {
                        VStack(spacing: 2) {
                            Text("HOLD")
                            Text(e.playerHolds == 0 ? "twice = out" : "once more = out")
                                .font(Attic.serif(10))
                        }
                    }
                    .buttonStyle(AtticButtonStyle(fill: Attic.green))
                    .disabled(!e.awaitingPlayer)
                    .opacity(e.awaitingPlayer ? 1 : 0.45)
                }
                if !e.playerCanAffordAsk {
                    Text("You can't cover that bid plus the buyer's premium.")
                        .font(Attic.serif(11))
                        .foregroundColor(Attic.red)
                }
            }
        }
    }
}

// MARK: - Lot result interstitial

struct LotResultCard: View {
    @EnvironmentObject var store: AtticStore
    let result: LotResult
    @ObservedObject var session: AuctionDaySession

    var lot: Lot? {
        session.day?.lots.first { $0.id == result.id } ?? session.engine?.lot
    }

    var body: some View {
        ScrollView {
            VStack(spacing: 14) {
                Spacer().frame(height: 24)
                if let lot = lot {
                    LotGlyphView(lot: lot, size: 84)
                    Text(lot.name)
                        .font(Attic.serif(22, bold: true))
                        .foregroundColor(Attic.ink)
                        .multilineTextAlignment(.center)
                    Group {
                        if result.winner == -1 {
                            Text("Sold to you for \(auaMoney(result.hammer))")
                                .foregroundColor(Attic.green)
                        } else if result.winner == -2 {
                            Text("Passed — no sale")
                                .foregroundColor(Attic.inkSoft)
                        } else {
                            Text("Sold to \(result.winnerName) for \(auaMoney(result.hammer))")
                                .foregroundColor(Attic.red)
                        }
                    }
                    .font(Attic.serif(16, bold: true))

                    VStack(spacing: 8) {
                        row("True value", auaMoney(lot.trueValue), Attic.brass)
                        if let est = session.day?.estimates[lot.id] {
                            let acc = abs(Double(est - lot.trueValue)) / Double(max(1, lot.trueValue))
                            row("Your estimate", auaMoney(est), acc <= 0.15 ? Attic.green : Attic.oak)
                            row("Accuracy", acc <= 0.15 ? "Sharp Eye! (\(Int(acc * 100))% off)" : "\(Int(acc * 100))% off",
                                acc <= 0.15 ? Attic.green : Attic.inkSoft)
                        }
                        if result.winner == -1 {
                            row("Buyer's premium", auaMoney(result.premium), Attic.oak)
                            let cost = result.hammer + result.premium
                            row("Paper margin", auaMoney(lot.trueValue - cost),
                                lot.trueValue >= cost ? Attic.green : Attic.red)
                        }
                    }
                    .atticCard()

                    if lot.isLegendary && result.winner == -1 {
                        Text("A legendary piece enters your codex.")
                            .font(Attic.serif(14, bold: true))
                            .foregroundColor(Attic.brass)
                    }
                }

                Button(isLastLot ? "Settle the Day" : "Next Lot") {
                    if isLastLot {
                        session.finishDay()
                    } else {
                        session.nextLot()
                    }
                    FX.lightTap(store.state.hapticsOn)
                }
                .buttonStyle(AtticButtonStyle(fill: Attic.red))
                .padding(.bottom, 30)
            }
            .padding(.horizontal, 24)
        }
    }

    var isLastLot: Bool {
        guard let day = session.day else { return true }
        return day.lotIndex >= day.lots.count
    }

    func row(_ label: String, _ value: String, _ color: Color) -> some View {
        HStack {
            Text(label)
                .font(Attic.serif(13))
                .foregroundColor(Attic.inkSoft)
            Spacer()
            Text(value)
                .font(Attic.mono(14, bold: true))
                .foregroundColor(color)
        }
    }
}

// MARK: - Day summary

struct DaySummaryView: View {
    @EnvironmentObject var store: AtticStore
    let summary: DaySummary
    let onDone: () -> Void

    var body: some View {
        ScrollView {
            VStack(spacing: 14) {
                Spacer().frame(height: 20)
                GlyphIcon(.gavel, size: 52, color: Attic.oak, lineWidth: 2.2)
                Text(summary.isDaily ? "Daily Auction Complete" : "Sale Concluded")
                    .font(Attic.serif(24, bold: true))
                    .foregroundColor(Attic.ink)
                    .multilineTextAlignment(.center)
                Text(summary.venueName)
                    .font(Attic.serif(14))
                    .foregroundColor(Attic.inkSoft)

                HStack(spacing: 8) {
                    StatTile(label: "Lots won", value: "\(summary.lotsWonToday)")
                    StatTile(label: "Spent", value: auaMoney(summary.spentToday))
                    StatTile(label: "Paper margin", value: auaMoney(summary.paperProfit))
                }

                VStack(spacing: 8) {
                    HStack {
                        Text("Sharp Eye appraisals")
                            .font(Attic.serif(13))
                            .foregroundColor(Attic.inkSoft)
                        Spacer()
                        Text("\(summary.sharpCount) of \(summary.estimatedCount)")
                            .font(Attic.mono(14, bold: true))
                            .foregroundColor(summary.sharpCount > 0 ? Attic.green : Attic.inkSoft)
                    }
                    HStack {
                        Text("Appraisal bonus paid")
                            .font(Attic.serif(13))
                            .foregroundColor(Attic.inkSoft)
                        Spacer()
                        MoneyText(value: summary.sharpBonus, size: 14, color: Attic.brass)
                    }
                    if summary.isDaily {
                        HStack {
                            Text("Daily score")
                                .font(Attic.serif(13))
                                .foregroundColor(Attic.inkSoft)
                            Spacer()
                            MoneyText(value: summary.dailyScore, size: 14, color: Attic.green)
                        }
                        HStack {
                            Text("Streak")
                                .font(Attic.serif(13))
                                .foregroundColor(Attic.inkSoft)
                            Spacer()
                            Text("\(summary.dailyStreak) day\(summary.dailyStreak == 1 ? "" : "s")")
                                .font(Attic.mono(14, bold: true))
                                .foregroundColor(Attic.red)
                        }
                    }
                }
                .atticCard()

                if summary.lotsWonToday > 0 {
                    Text("Your winnings are in the Shop tab. List them, weigh the offers, and turn hammer prices into profit.")
                        .font(Attic.serif(13))
                        .foregroundColor(Attic.inkSoft)
                        .multilineTextAlignment(.center)
                }

                Button("Back to the Attic") { onDone() }
                    .buttonStyle(AtticButtonStyle(fill: Attic.green))
                    .padding(.bottom, 30)
            }
            .padding(.horizontal, 20)
        }
    }
}
