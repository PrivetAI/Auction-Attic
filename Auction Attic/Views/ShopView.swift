import SwiftUI

struct ShopTabView: View {
    @EnvironmentObject var store: AtticStore
    @State private var editingItem: OwnedItem? = nil

    var body: some View {
        NavigationView {
            ScrollView {
                VStack(spacing: 14) {
                    Text("Your Shopfront")
                        .font(Attic.serif(26, bold: true))
                        .foregroundColor(Attic.ink)
                        .padding(.top, 8)
                    LedgerHeader()

                    openShopCard

                    if store.state.inventory.isEmpty {
                        VStack(spacing: 10) {
                            GlyphIcon(.shopfront, size: 54, color: Attic.oak.opacity(0.5), lineWidth: 1.8)
                            Text("The shelves are bare.")
                                .font(Attic.serif(16, bold: true))
                                .foregroundColor(Attic.inkSoft)
                            Text("Win lots at auction and they'll appear here, ready to price and sell.")
                                .font(Attic.serif(13))
                                .foregroundColor(Attic.inkSoft)
                                .multilineTextAlignment(.center)
                        }
                        .padding(.vertical, 30)
                    } else {
                        SectionTitle("Inventory (\(store.state.inventory.count))")
                        ForEach(store.state.inventory) { item in
                            itemCard(item)
                        }
                    }
                    Spacer().frame(height: 20)
                }
                .padding(.horizontal, 16)
            }
            .background(Attic.cream.ignoresSafeArea())
            .navigationBarHidden(true)
        }
        .navigationViewStyle(StackNavigationViewStyle())
        .sheet(item: $editingItem) { item in
            AskPriceSheet(item: item)
                .environmentObject(store)
        }
    }

    var openShopCard: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                GlyphIcon(.shopfront, size: 20, color: Attic.green, lineWidth: 1.6)
                Text("Trade for a Day")
                    .font(Attic.serif(17, bold: true))
                    .foregroundColor(Attic.ink)
            }
            Text("Open the shop and let the day pass: fresh offers arrive for every listed item. Shelf fee \(auaMoney(MarketEngine.shelfFeePerItem)) per listed item\(store.hasPerk(5) ? " — waived by Shelf Space" : "").")
                .font(Attic.serif(12))
                .foregroundColor(Attic.inkSoft)
                .fixedSize(horizontal: false, vertical: true)
            Button("Open Shop (Advance to Day \(store.state.day + 1))") {
                store.restDay()
                FX.cash(store.state.soundOn)
                FX.lightTap(store.state.hapticsOn)
            }
            .buttonStyle(AtticButtonStyle())
            .disabled(store.state.activeDay != nil)
            .opacity(store.state.activeDay == nil ? 1 : 0.45)
            if store.state.activeDay != nil {
                Text("Finish your auction day first.")
                    .font(Attic.serif(12))
                    .foregroundColor(Attic.red)
            }
        }
        .atticCard()
    }

    func itemCard(_ item: OwnedItem) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 12) {
                LotGlyphView(lot: item.lot, size: 46)
                VStack(alignment: .leading, spacing: 2) {
                    Text(item.lot.name)
                        .font(Attic.serif(15, bold: true))
                        .foregroundColor(Attic.ink)
                        .lineLimit(2)
                    HStack(spacing: 4) {
                        Text("Paid \(auaMoney(item.hammerPrice + item.premiumPaid))")
                            .font(Attic.mono(11))
                            .foregroundColor(Attic.oak)
                        Text("· Day \(item.dayAcquired)")
                            .font(Attic.mono(11))
                            .foregroundColor(Attic.inkSoft)
                    }
                }
                Spacer()
            }

            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text("Asking price")
                        .font(Attic.serif(11))
                        .foregroundColor(Attic.inkSoft)
                    MoneyText(value: item.askPrice, size: 16, color: Attic.green)
                }
                Spacer()
                Button("Set Price") { editingItem = item }
                    .buttonStyle(AtticButtonStyle(fill: Attic.paper, textColor: Attic.oak, compact: true))
                Button(item.listed ? "Unlist" : "List for Sale") {
                    store.setListed(itemId: item.id, listed: !item.listed)
                    FX.lightTap(store.state.hapticsOn)
                }
                .buttonStyle(AtticButtonStyle(fill: item.listed ? Attic.oak : Attic.green, compact: true))
            }

            if item.listed {
                if item.offers.isEmpty {
                    Text("Listed. Offers arrive each day the shop trades.")
                        .font(Attic.serif(12))
                        .italic()
                        .foregroundColor(Attic.inkSoft)
                } else {
                    VStack(spacing: 6) {
                        ForEach(item.offers) { offer in
                            offerRow(item: item, offer: offer)
                        }
                    }
                }
            }
        }
        .atticCard()
    }

    func offerRow(item: OwnedItem, offer: BuyerOffer) -> some View {
        let cost = item.hammerPrice + item.premiumPaid
        let net = offer.amount - MarketEngine.saleFee(on: offer.amount)
        let profit = net - cost
        return HStack(spacing: 8) {
            VStack(alignment: .leading, spacing: 1) {
                Text(offer.buyerName)
                    .font(Attic.serif(12, bold: true))
                    .foregroundColor(Attic.ink)
                    .lineLimit(1)
                Text("Net \(auaMoney(net)) after fees · \(profit >= 0 ? "+" : "")\(auaMoney(profit))")
                    .font(Attic.mono(10))
                    .foregroundColor(profit >= 0 ? Attic.green : Attic.red)
            }
            Spacer()
            MoneyText(value: offer.amount, size: 14, color: Attic.ink)
            Button("Accept") {
                store.acceptOffer(itemId: item.id, offer: offer)
            }
            .buttonStyle(AtticButtonStyle(fill: Attic.brass, textColor: Attic.ink, compact: true))
        }
        .padding(8)
        .background(
            RoundedRectangle(cornerRadius: 8)
                .fill(Attic.cream)
                .overlay(RoundedRectangle(cornerRadius: 8).stroke(Attic.oak.opacity(0.25), lineWidth: 1))
        )
    }
}

// MARK: - Ask price editor

struct AskPriceSheet: View {
    @EnvironmentObject var store: AtticStore
    @Environment(\.presentationMode) var presentationMode
    let item: OwnedItem
    @State private var text: String = ""

    var body: some View {
        NavigationView {
            ScrollView {
                VStack(spacing: 14) {
                    LotGlyphView(lot: item.lot, size: 64)
                        .padding(.top, 12)
                    Text(item.lot.name)
                        .font(Attic.serif(18, bold: true))
                        .foregroundColor(Attic.ink)
                        .multilineTextAlignment(.center)
                    Text("You paid \(auaMoney(item.hammerPrice + item.premiumPaid)). A keen asking price draws more offers; a greedy one thins the crowd.")
                        .font(Attic.serif(13))
                        .foregroundColor(Attic.inkSoft)
                        .multilineTextAlignment(.center)
                    EstimatePad(text: $text)
                    Button("Set Asking Price") {
                        if let v = Int(text), v > 0 {
                            store.setAsk(itemId: item.id, price: v)
                            FX.lightTap(store.state.hapticsOn)
                            presentationMode.wrappedValue.dismiss()
                        }
                    }
                    .buttonStyle(AtticButtonStyle(fill: Attic.green))
                    .opacity(Int(text).map { $0 > 0 } == true ? 1 : 0.45)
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
        .onAppear { text = String(item.askPrice) }
    }
}
