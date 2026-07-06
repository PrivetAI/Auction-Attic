import SwiftUI

// MARK: - Auction tab root

struct AuctionTabView: View {
    @EnvironmentObject var store: AtticStore
    @State private var showAuction = false

    var body: some View {
        NavigationView {
            Group {
                if store.state.activeDay != nil {
                    DayPreviewView(showAuction: $showAuction)
                } else {
                    VenueListView()
                }
            }
            .navigationBarHidden(true)
            .background(Attic.cream.ignoresSafeArea())
            .fullScreenCover(isPresented: $showAuction) {
                LiveAuctionView()
                    .environmentObject(store)
            }
        }
        .navigationViewStyle(StackNavigationViewStyle())
    }
}

// MARK: - Venue selection

struct VenueListView: View {
    @EnvironmentObject var store: AtticStore

    var body: some View {
        ScrollView {
            VStack(spacing: 14) {
                Text("Auction Attic")
                    .font(Attic.serif(28, bold: true))
                    .foregroundColor(Attic.ink)
                    .padding(.top, 8)
                LedgerHeader()

                dailyCard

                SectionTitle("Auction Houses")
                ForEach(ContentLibrary.venues) { venue in
                    venueCard(venue)
                }
                Text("Reputation grows with realized profit. Better rooms mean richer lots — and sharper rivals.")
                    .font(Attic.serif(12))
                    .foregroundColor(Attic.inkSoft)
                    .multilineTextAlignment(.center)
                    .padding(.bottom, 20)
            }
            .padding(.horizontal, 16)
        }
    }

    var dailyCard: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                GlyphIcon(.sparkle, size: 20, color: Attic.brass, lineWidth: 1.6)
                Text("Daily Auction")
                    .font(Attic.serif(18, bold: true))
                    .foregroundColor(Attic.ink)
                Spacer()
                if store.state.dailyStreak > 0 {
                    Text("Streak \(store.state.dailyStreak)")
                        .font(Attic.mono(12, bold: true))
                        .foregroundColor(Attic.red)
                }
            }
            Text("One special catalog per day at \(store.dailyVenue.name). Same lots for everyone — make it count.")
                .font(Attic.serif(13))
                .foregroundColor(Attic.inkSoft)
                .fixedSize(horizontal: false, vertical: true)
            if store.state.dailyBestScore > 0 {
                HStack(spacing: 4) {
                    Text("Best score:")
                        .font(Attic.serif(12))
                        .foregroundColor(Attic.inkSoft)
                    MoneyText(value: store.state.dailyBestScore, size: 12, color: Attic.green)
                }
            }
            if store.dailyAvailable {
                Button("Take Today's Catalog") {
                    store.startDay(venue: store.dailyVenue, daily: true)
                    FX.thump(store.state.hapticsOn)
                }
                .buttonStyle(AtticButtonStyle(fill: Attic.brass, textColor: Attic.ink))
            } else {
                Text(store.state.activeDay == nil ? "Played today — come back tomorrow." : "Finish your current auction first.")
                    .font(Attic.serif(13, bold: true))
                    .foregroundColor(Attic.oak)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 8)
            }
        }
        .atticCard()
    }

    func venueCard(_ venue: Venue) -> some View {
        let unlocked = store.venueUnlocked(venue)
        return VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text(venue.name)
                    .font(Attic.serif(18, bold: true))
                    .foregroundColor(unlocked ? Attic.ink : Attic.inkSoft)
                Spacer()
                if !unlocked {
                    GlyphIcon(.lock, size: 18, color: Attic.oak, lineWidth: 1.5)
                }
            }
            Text(venue.subtitle)
                .font(Attic.serif(13))
                .foregroundColor(Attic.inkSoft)
                .fixedSize(horizontal: false, vertical: true)
            HStack {
                Text("Lots \(auaMoney(venue.minValue))–\(auaMoney(venue.maxValue))")
                    .font(Attic.mono(11))
                    .foregroundColor(Attic.green)
                Spacer()
                Text("Premium \(Int((store.premiumRate(for: venue) * 100).rounded()))%")
                    .font(Attic.mono(11))
                    .foregroundColor(Attic.oak)
            }
            if unlocked {
                Button("Attend Sale") {
                    store.startDay(venue: venue, daily: false)
                    FX.thump(store.state.hapticsOn)
                }
                .buttonStyle(AtticButtonStyle())
            } else {
                Text("Requires \(ContentLibrary.repTierNames[venue.repTierRequired]) reputation")
                    .font(Attic.serif(12, bold: true))
                    .foregroundColor(Attic.red.opacity(0.85))
            }
        }
        .atticCard()
    }
}

// MARK: - Day preview / appraisal

struct DayPreviewView: View {
    @EnvironmentObject var store: AtticStore
    @Binding var showAuction: Bool
    @State private var inspecting: Lot? = nil

    var day: ActiveDay? { store.state.activeDay }
    var venue: Venue { store.activeVenue ?? ContentLibrary.venues[0] }

    var body: some View {
        ScrollView {
            VStack(spacing: 12) {
                if let day = day {
                    Text(day.isDaily ? "Daily Auction" : venue.name)
                        .font(Attic.serif(24, bold: true))
                        .foregroundColor(Attic.ink)
                        .padding(.top, 8)
                    Text("Preview & Appraisal")
                        .font(Attic.serif(14))
                        .foregroundColor(Attic.inkSoft)
                    LedgerHeader()

                    HStack(spacing: 8) {
                        GlyphIcon(.loupe, size: 16, color: Attic.green, lineWidth: 1.5)
                        Text("Inspect each lot and write your estimate. Within 15% of true value pays a Sharp Eye bonus.")
                            .font(Attic.serif(12))
                            .foregroundColor(Attic.inkSoft)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                    .atticCard(padding: 10)

                    ForEach(day.lots) { lot in
                        lotRow(lot, day: day)
                    }

                    if day.lotIndex >= day.lots.count {
                        Button("Settle the Day") { showAuction = true }
                            .buttonStyle(AtticButtonStyle(fill: Attic.brass, textColor: Attic.ink))
                    } else {
                        Button(day.stage == 1 || day.lotIndex > 0 ? "Resume the Auction" : "To the Rostrum") {
                            store.markAuctionStage()
                            showAuction = true
                            FX.gavel(store.state.soundOn)
                        }
                        .buttonStyle(AtticButtonStyle(fill: Attic.red))
                    }

                    if day.lotIndex == 0 && day.stage == 0 && !day.isDaily {
                        Button("Leave Without Bidding") {
                            store.abandonDay()
                        }
                        .buttonStyle(AtticButtonStyle(fill: Attic.paper, textColor: Attic.oak))
                        .padding(.bottom, 20)
                    } else {
                        Spacer().frame(height: 20)
                    }
                }
            }
            .padding(.horizontal, 16)
        }
        .sheet(item: $inspecting) { lot in
            LotInspectView(lot: lot)
                .environmentObject(store)
        }
    }

    func lotRow(_ lot: Lot, day: ActiveDay) -> some View {
        let estimate = day.estimates[lot.id]
        let resolved = day.results.contains { $0.id == lot.id }
        return Button(action: { if !resolved { inspecting = lot } }) {
            HStack(spacing: 12) {
                LotGlyphView(lot: lot, size: 48)
                VStack(alignment: .leading, spacing: 3) {
                    Text(lot.name)
                        .font(Attic.serif(15, bold: true))
                        .foregroundColor(Attic.ink)
                        .lineLimit(2)
                        .multilineTextAlignment(.leading)
                    Text(ContentLibrary.info(lot.category).name)
                        .font(Attic.serif(11))
                        .foregroundColor(Attic.inkSoft)
                    HStack(spacing: 4) {
                        Text("Opens at")
                            .font(Attic.serif(11))
                            .foregroundColor(Attic.inkSoft)
                        MoneyText(value: lot.openingBid, size: 11, color: Attic.oak)
                    }
                }
                Spacer()
                VStack(alignment: .trailing, spacing: 4) {
                    if resolved {
                        Text(resultLabel(lot, day: day))
                            .font(Attic.serif(11, bold: true))
                            .foregroundColor(resultColor(lot, day: day))
                    } else if let est = estimate {
                        Text("Est.")
                            .font(Attic.serif(10))
                            .foregroundColor(Attic.inkSoft)
                        MoneyText(value: est, size: 13, color: Attic.green)
                    } else {
                        Text("No estimate")
                            .font(Attic.serif(11))
                            .foregroundColor(Attic.red.opacity(0.8))
                    }
                    if !resolved {
                        GlyphIcon(.chevronRight, size: 14, color: Attic.oak, lineWidth: 1.5)
                    }
                }
            }
            .atticCard(padding: 10)
            .opacity(resolved ? 0.55 : 1.0)
        }
        .buttonStyle(PlainButtonStyle())
    }

    func resultLabel(_ lot: Lot, day: ActiveDay) -> String {
        guard let r = day.results.first(where: { $0.id == lot.id }) else { return "" }
        if r.winner == -1 { return "Yours" }
        if r.winner == -2 { return "Passed" }
        return "Lost"
    }

    func resultColor(_ lot: Lot, day: ActiveDay) -> Color {
        guard let r = day.results.first(where: { $0.id == lot.id }) else { return Attic.inkSoft }
        if r.winner == -1 { return Attic.green }
        if r.winner == -2 { return Attic.inkSoft }
        return Attic.red
    }
}

// MARK: - Lot inspection & estimate entry

struct LotInspectView: View {
    @EnvironmentObject var store: AtticStore
    @Environment(\.presentationMode) var presentationMode
    let lot: Lot
    @State private var estimateText: String = ""

    var hasLoupe: Bool { store.hasPerk(0) }
    var hasWire: Bool { store.hasPerk(6) }

    var body: some View {
        NavigationView {
            ScrollView {
                VStack(spacing: 14) {
                    LotGlyphView(lot: lot, size: 92)
                        .padding(.top, 10)
                    Text(lot.name)
                        .font(Attic.serif(22, bold: true))
                        .foregroundColor(Attic.ink)
                        .multilineTextAlignment(.center)
                    Text(ContentLibrary.info(lot.category).name)
                        .font(Attic.serif(13))
                        .foregroundColor(Attic.inkSoft)
                    if lot.isLegendary {
                        Text("A whispered-about piece — a legendary find.")
                            .font(Attic.serif(13, bold: true))
                            .foregroundColor(Attic.brass)
                    }
                    Text("“\(lot.flavor)”")
                        .font(Attic.serif(14))
                        .italic()
                        .foregroundColor(Attic.inkSoft)
                        .multilineTextAlignment(.center)
                        .padding(.horizontal, 8)

                    HStack {
                        Text("Opening bid")
                            .font(Attic.serif(13))
                            .foregroundColor(Attic.inkSoft)
                        Spacer()
                        MoneyText(value: lot.openingBid, size: 15, color: Attic.oak)
                        if hasWire {
                            demandArrow
                        }
                    }
                    .atticCard(padding: 10)

                    SectionTitle("Inspection Notes")
                    VStack(spacing: 8) {
                        ForEach(lot.details) { detail in
                            detailRow(detail)
                        }
                    }

                    SectionTitle("Your Estimate")
                    EstimatePad(text: $estimateText)
                    Button("Record Estimate") {
                        if let v = Int(estimateText), v > 0 {
                            store.setEstimate(lotId: lot.id, value: v)
                            FX.lightTap(store.state.hapticsOn)
                            presentationMode.wrappedValue.dismiss()
                        }
                    }
                    .buttonStyle(AtticButtonStyle(fill: Attic.green))
                    .opacity(Int(estimateText).map { $0 > 0 } == true ? 1 : 0.45)
                    .padding(.bottom, 24)
                }
                .padding(.horizontal, 16)
            }
            .background(Attic.cream.ignoresSafeArea())
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Close") { presentationMode.wrappedValue.dismiss() }
                        .font(Attic.serif(15, bold: true))
                        .foregroundColor(Attic.oak)
                }
            }
        }
        .navigationViewStyle(StackNavigationViewStyle())
        .onAppear {
            if let est = store.state.activeDay?.estimates[lot.id] {
                estimateText = String(est)
            }
        }
    }

    var demandArrow: some View {
        let bucket = AttributeBuckets.demand(lot.attrs.demand)
        let kind: GlyphKind = bucket == 2 ? .arrowUp : (bucket == 0 ? .arrowDown : .dash)
        let color: Color = bucket == 2 ? Attic.green : (bucket == 0 ? Attic.red : Attic.oak)
        return HStack(spacing: 2) {
            GlyphIcon(kind, size: 14, color: color, lineWidth: 1.6)
            Text("demand")
                .font(Attic.serif(10))
                .foregroundColor(color)
        }
    }

    func detailRow(_ detail: LotDetail) -> some View {
        let concealed = detail.concealed && !hasLoupe
        return HStack(alignment: .top, spacing: 10) {
            GlyphIcon(concealed ? .lock : .loupe, size: 16,
                      color: concealed ? Attic.oak : Attic.green, lineWidth: 1.4)
                .padding(.top, 2)
            VStack(alignment: .leading, spacing: 2) {
                Text(concealed ? "Concealed Detail" : detail.kind.label)
                    .font(Attic.serif(11, bold: true))
                    .foregroundColor(Attic.inkSoft)
                    .textCase(.uppercase)
                Text(concealed ? "Something is written here, but you can't quite make it out. A Jeweler's Loupe would help." : detail.text)
                    .font(Attic.serif(14))
                    .foregroundColor(concealed ? Attic.inkSoft : Attic.ink)
                    .fixedSize(horizontal: false, vertical: true)
            }
            Spacer(minLength: 0)
        }
        .atticCard(padding: 10)
    }
}

// MARK: - Custom numeric estimate pad

struct EstimatePad: View {
    @Binding var text: String

    var display: String {
        text.isEmpty ? "—" : auaMoney(Int(text) ?? 0)
    }

    var body: some View {
        VStack(spacing: 8) {
            Text(display)
                .font(Attic.mono(26, bold: true))
                .foregroundColor(Attic.ink)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 8)
                .background(
                    RoundedRectangle(cornerRadius: 8)
                        .fill(Color.white.opacity(0.6))
                        .overlay(RoundedRectangle(cornerRadius: 8).stroke(Attic.oak.opacity(0.4), lineWidth: 1))
                )
            let rows: [[String]] = [["1", "2", "3"], ["4", "5", "6"], ["7", "8", "9"], ["C", "0", "⌫"]]
            ForEach(0..<4, id: \.self) { r in
                HStack(spacing: 8) {
                    ForEach(rows[r], id: \.self) { key in
                        Button(action: { press(key) }) {
                            Group {
                                if key == "⌫" {
                                    GlyphIcon(.cross, size: 16, color: Attic.red, lineWidth: 1.8)
                                } else {
                                    Text(key)
                                        .font(Attic.mono(20, bold: true))
                                        .foregroundColor(key == "C" ? Attic.red : Attic.ink)
                                }
                            }
                            .frame(maxWidth: .infinity)
                            .frame(height: 44)
                            .background(
                                RoundedRectangle(cornerRadius: 8)
                                    .fill(Attic.paper)
                                    .overlay(RoundedRectangle(cornerRadius: 8).stroke(Attic.oak.opacity(0.35), lineWidth: 1))
                            )
                        }
                        .buttonStyle(PlainButtonStyle())
                    }
                }
            }
        }
    }

    func press(_ key: String) {
        switch key {
        case "C":
            text = ""
        case "⌫":
            if !text.isEmpty { text.removeLast() }
        default:
            if text.count < 7 {
                if text == "0" { text = key } else { text += key }
            }
        }
    }
}
