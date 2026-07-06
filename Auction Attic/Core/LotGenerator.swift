import Foundation

/// Deterministic lot & catalog generation. Everything derives from the seed.
enum LotGenerator {

    // MARK: - Value formula

    static let rarityMult: [Double] = [0.6, 1.0, 1.7, 2.8, 4.5]        // rarity 1...5
    static let eraMult: [Double] = [0.9, 1.1, 1.4, 1.8]                // era 1...4
    static let prestigeMult: [Double] = [0.85, 1.0, 1.15, 1.35, 1.6]   // prestige 1...5

    static func conditionMult(_ c: Int) -> Double {
        0.35 + 0.9 * (Double(max(0, min(100, c))) / 100.0)
    }

    static func computeValue(attrs: LotAttributes, venue: Venue) -> Int {
        let raw = Double(venue.baseValue)
            * rarityMult[max(1, min(5, attrs.rarity)) - 1]
            * eraMult[max(1, min(4, attrs.era)) - 1]
            * conditionMult(attrs.condition)
            * prestigeMult[max(1, min(5, attrs.prestige)) - 1]
            * attrs.demand
        let clamped = max(Double(venue.minValue), min(Double(venue.maxValue), raw))
        let rounded = Int((clamped / 5.0).rounded()) * 5
        return max(venue.minValue, min(venue.maxValue, rounded))
    }

    static func openingBid(forValue value: Int) -> Int {
        let raw = Double(value) * 0.25
        return max(10, Int((raw / 5.0).rounded()) * 5)
    }

    // MARK: - Attribute rolls

    private static func rollRarity(rng: inout SplitMix64, venueTier: Int) -> Int {
        // Higher venues skew rarer.
        let roll = rng.nextDouble()
        switch venueTier {
        case 0: return roll < 0.45 ? 1 : (roll < 0.80 ? 2 : (roll < 0.95 ? 3 : 4))
        case 1: return roll < 0.30 ? 1 : (roll < 0.65 ? 2 : (roll < 0.90 ? 3 : (roll < 0.98 ? 4 : 5)))
        case 2: return roll < 0.15 ? 1 : (roll < 0.50 ? 2 : (roll < 0.82 ? 3 : (roll < 0.96 ? 4 : 5)))
        case 3: return roll < 0.08 ? 2 : (roll < 0.45 ? 2 : (roll < 0.75 ? 3 : (roll < 0.93 ? 4 : 5)))
        default: return roll < 0.30 ? 3 : (roll < 0.72 ? 3 : (roll < 0.92 ? 4 : 5))
        }
    }

    private static func rollPrestige(rng: inout SplitMix64, venueTier: Int) -> Int {
        let base = rng.int(in: 1...5)
        return min(5, base + (venueTier >= 3 ? 1 : 0))
    }

    // MARK: - Detail construction

    static func buildDetails(attrs: LotAttributes, category: LotCategory, rng: inout SplitMix64) -> [LotDetail] {
        // Condition report always included; sample 3...5 of the remaining kinds.
        var kinds: [DetailKind] = [.conditionReport]
        var others: [DetailKind] = [.makersMark, .dateStamp, .provenance, .material, .oddity]
        let extraCount = rng.int(in: 3...5)
        for _ in 0..<extraCount {
            guard !others.isEmpty else { break }
            let idx = rng.int(in: 0...(others.count - 1))
            kinds.append(others.remove(at: idx))
        }
        // One non-condition detail is concealed (revealed by the Loupe perk).
        let concealIdx = kinds.count > 1 ? rng.int(in: 1...(kinds.count - 1)) : -1
        var details: [LotDetail] = []
        for (i, kind) in kinds.enumerated() {
            let bucket = AttributeBuckets.bucket(for: kind, attrs: attrs)
            let pool = ContentLibrary.detailPool(kind: kind, bucket: bucket, category: category)
            let text = rng.pick(pool)
            details.append(LotDetail(id: i, kind: kind, bucket: bucket, text: text, concealed: i == concealIdx))
        }
        return details
    }

    // MARK: - Single lot

    static func makeLot(idPrefix: String, index: Int, venue: Venue, rng: inout SplitMix64,
                        allowLegendary: Bool) -> Lot {
        // Rare legendary appearance.
        if allowLegendary && rng.chance(0.03) {
            let def = rng.pick(ContentLibrary.legendaries)
            return makeLegendaryLot(idPrefix: idPrefix, index: index, def: def, venue: venue, rng: &rng)
        }
        let category = LotCategory(rawValue: rng.int(in: 0...11)) ?? .curiosities
        let attrs = LotAttributes(
            rarity: rollRarity(rng: &rng, venueTier: venue.id),
            era: rng.int(in: 1...4),
            condition: rng.int(in: 5...100),
            prestige: rollPrestige(rng: &rng, venueTier: venue.id),
            demand: rng.double(in: 0.8...1.3)
        )
        let value = computeValue(attrs: attrs, venue: venue)
        let info = ContentLibrary.info(category)
        let adj = rng.pick(ContentLibrary.eraAdjectives[AttributeBuckets.era(attrs.era)])
        let noun = rng.pick(info.nouns)
        let flavor = rng.pick(ContentLibrary.flavorLines)
        let details = buildDetails(attrs: attrs, category: category, rng: &rng)
        return Lot(id: "\(idPrefix)-\(index)", category: category, name: "\(adj) \(noun)",
                   flavor: flavor, attrs: attrs, details: details, trueValue: value,
                   openingBid: openingBid(forValue: value), isLegendary: false, legendaryId: -1)
    }

    static func makeLegendaryLot(idPrefix: String, index: Int, def: ContentLibrary.LegendaryDef,
                                 venue: Venue, rng: inout SplitMix64) -> Lot {
        let category = ContentLibrary.legendaryCategory(def.id)
        let attrs = LotAttributes(
            rarity: 5,
            era: def.era,
            condition: rng.int(in: 60...95),
            prestige: 5,
            demand: rng.double(in: 1.16...1.3)
        )
        let value = computeValue(attrs: attrs, venue: venue)
        let details = buildDetails(attrs: attrs, category: category, rng: &rng)
        return Lot(id: "\(idPrefix)-\(index)L", category: category, name: def.name,
                   flavor: def.lore, attrs: attrs, details: details, trueValue: value,
                   openingBid: openingBid(forValue: value), isLegendary: true, legendaryId: def.id)
    }

    // MARK: - Catalog

    static func catalog(venue: Venue, seed: UInt64) -> [Lot] {
        var rng = SplitMix64(seed: seed)
        let count = rng.int(in: venue.lotCount)
        var lots: [Lot] = []
        var legendaryUsed = false
        for i in 0..<count {
            let allowLegendary = !legendaryUsed && venue.id >= 1
            let lot = makeLot(idPrefix: String(seed, radix: 36), index: i, venue: venue,
                              rng: &rng, allowLegendary: allowLegendary)
            if lot.isLegendary { legendaryUsed = true }
            lots.append(lot)
        }
        return lots
    }

    // MARK: - Day setup (AI roster)

    struct DaySetup {
        var personas: [AIPersona]
        var names: [String]
        var budgets: [Int]
        var favoriteCategories: [Int]
    }

    static func daySetup(venue: Venue, seed: UInt64) -> DaySetup {
        var rng = SplitMix64(seed: auaMixSeed([seed, 0xB1DDE2]))
        var personas: [AIPersona] = [.curator, .flipper, .sentimental, .hawk]
        if venue.hasRival { personas.append(.rival) }
        var names: [String] = []
        var budgets: [Int] = []
        for p in personas {
            names.append(rng.pick(ContentLibrary.namePool(p)))
            let mult: ClosedRange<Double>
            switch p {
            case .curator: mult = 0.9...1.6
            case .flipper: mult = 0.8...1.2
            case .sentimental: mult = 0.7...1.1
            case .hawk: mult = 0.5...0.9
            case .rival: mult = 1.0...1.5
            }
            budgets.append(Int(Double(venue.maxValue) * rng.double(in: mult)))
        }
        var cats = Array(0...11)
        var favorites: [Int] = []
        for _ in 0..<3 {
            let idx = rng.int(in: 0...(cats.count - 1))
            favorites.append(cats.remove(at: idx))
        }
        return DaySetup(personas: personas, names: names, budgets: budgets, favoriteCategories: favorites)
    }
}
