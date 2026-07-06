import Foundation

/// Shopfront: deterministic daily buyer offers for listed items.
enum MarketEngine {

    static let saleFeeRate = 0.05
    static let shelfFeePerItem = 2

    /// Offers arriving for one listed item on a given day.
    static func dailyOffers(item: OwnedItem, day: Int, gameSeed: UInt64,
                            repTier: Int, silverTongue: Bool) -> [BuyerOffer] {
        var rng = SplitMix64(seed: auaMixSeed([gameSeed, UInt64(day), auaStableHash(item.id), 0x0FFE2]))
        let base = Double(item.saleBase)
        let ask = Double(max(1, item.askPrice))
        let ratio = ask / base
        // A fair or keen asking price attracts more interest.
        let count: Int
        if ratio < 0.9 { count = rng.int(in: 2...3) }
        else if ratio <= 1.2 { count = rng.int(in: 1...2) }
        else { count = 1 }
        let demandBucket = AttributeBuckets.demand(item.lot.attrs.demand)
        let demandFactor = 1.0 + 0.04 * Double(demandBucket - 1)
        let repFactor = 1.0 + 0.02 * Double(repTier)
        let tongueFactor = silverTongue ? 1.05 : 1.0
        var offers: [BuyerOffer] = []
        for i in 0..<count {
            let spread = rng.double(in: 0.80...1.08)
            var amount = base * spread * demandFactor * repFactor * tongueFactor
            // Buyers never pay more than the ask when the ask is below their number.
            amount = min(amount, max(ask, base * 0.8))
            let rounded = max(1, Int((amount / 5.0).rounded()) * 5)
            offers.append(BuyerOffer(id: "\(item.id)-d\(day)-o\(i)",
                                     amount: rounded,
                                     buyerName: rng.pick(ContentLibrary.buyerNames)))
        }
        return offers.sorted { $0.amount > $1.amount }
    }

    /// Restorer's Kit: resale anchor after a light clean (+5 condition).
    static func restoredSaleBase(lot: Lot) -> Int {
        let before = LotGenerator.conditionMult(lot.attrs.condition)
        let after = LotGenerator.conditionMult(min(100, lot.attrs.condition + 5))
        let value = Double(lot.trueValue) * (after / before)
        return max(1, Int((value / 5.0).rounded()) * 5)
    }

    static func saleFee(on amount: Int) -> Int {
        Int((Double(amount) * saleFeeRate).rounded())
    }
}
