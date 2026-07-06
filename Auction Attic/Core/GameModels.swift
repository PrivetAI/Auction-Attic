import Foundation

// MARK: - Categories

enum LotCategory: Int, Codable, CaseIterable, Identifiable {
    case clocks = 0
    case porcelain = 1
    case paintings = 2
    case books = 3
    case toys = 4
    case silverware = 5
    case cameras = 6
    case radios = 7
    case jewelry = 8
    case furniture = 9
    case scientific = 10
    case curiosities = 11

    var id: Int { rawValue }
}

// MARK: - Detail kinds

enum DetailKind: Int, Codable, CaseIterable {
    case makersMark = 0
    case dateStamp = 1
    case conditionReport = 2
    case provenance = 3
    case material = 4
    case oddity = 5

    var label: String {
        switch self {
        case .makersMark: return "Maker's Mark"
        case .dateStamp: return "Date Stamp"
        case .conditionReport: return "Condition"
        case .provenance: return "Provenance"
        case .material: return "Material"
        case .oddity: return "Market Note"
        }
    }
}

// MARK: - Hidden attributes

struct LotAttributes: Codable, Equatable {
    var rarity: Int      // 1...5
    var era: Int         // 1...4 (1 = newest, 4 = oldest)
    var condition: Int   // 0...100
    var prestige: Int    // 1...5
    var demand: Double   // 0.8...1.3

    init(rarity: Int, era: Int, condition: Int, prestige: Int, demand: Double) {
        self.rarity = rarity
        self.era = era
        self.condition = condition
        self.prestige = prestige
        self.demand = demand
    }

    enum CodingKeys: String, CodingKey { case rarity, era, condition, prestige, demand }

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        rarity = (try? c.decodeIfPresent(Int.self, forKey: .rarity)) ?? 1
        era = (try? c.decodeIfPresent(Int.self, forKey: .era)) ?? 1
        condition = (try? c.decodeIfPresent(Int.self, forKey: .condition)) ?? 50
        prestige = (try? c.decodeIfPresent(Int.self, forKey: .prestige)) ?? 1
        demand = (try? c.decodeIfPresent(Double.self, forKey: .demand)) ?? 1.0
    }
}

// Bucket helpers shared by generator, validator and UI hints.
enum AttributeBuckets {
    static func condition(_ c: Int) -> Int {
        if c < 25 { return 0 }
        if c < 50 { return 1 }
        if c < 75 { return 2 }
        if c < 90 { return 3 }
        return 4
    }
    static func prestige(_ p: Int) -> Int { p <= 2 ? 0 : (p == 3 ? 1 : 2) }
    static func rarity(_ r: Int) -> Int { r <= 2 ? 0 : (r == 3 ? 1 : 2) }
    static func era(_ e: Int) -> Int { min(3, max(0, e - 1)) }
    static func demand(_ d: Double) -> Int { d < 0.95 ? 0 : (d <= 1.15 ? 1 : 2) }

    static func bucket(for kind: DetailKind, attrs: LotAttributes) -> Int {
        switch kind {
        case .makersMark: return prestige(attrs.prestige)
        case .dateStamp: return era(attrs.era)
        case .conditionReport: return condition(attrs.condition)
        case .provenance: return rarity(attrs.rarity)
        case .material: return prestige(attrs.prestige)
        case .oddity: return demand(attrs.demand)
        }
    }
}

// MARK: - Lot detail

struct LotDetail: Codable, Identifiable, Equatable {
    var id: Int
    var kind: DetailKind
    var bucket: Int      // attribute bucket this detail was generated from
    var text: String
    var concealed: Bool  // shown as "???" unless the Loupe perk is owned

    init(id: Int, kind: DetailKind, bucket: Int, text: String, concealed: Bool) {
        self.id = id
        self.kind = kind
        self.bucket = bucket
        self.text = text
        self.concealed = concealed
    }

    enum CodingKeys: String, CodingKey { case id, kind, bucket, text, concealed }

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        id = (try? c.decodeIfPresent(Int.self, forKey: .id)) ?? 0
        kind = (try? c.decodeIfPresent(DetailKind.self, forKey: .kind)) ?? .oddity
        bucket = (try? c.decodeIfPresent(Int.self, forKey: .bucket)) ?? 0
        text = (try? c.decodeIfPresent(String.self, forKey: .text)) ?? ""
        concealed = (try? c.decodeIfPresent(Bool.self, forKey: .concealed)) ?? false
    }
}

// MARK: - Lot

struct Lot: Codable, Identifiable, Equatable {
    var id: String
    var category: LotCategory
    var name: String
    var flavor: String
    var attrs: LotAttributes
    var details: [LotDetail]
    var trueValue: Int
    var openingBid: Int
    var isLegendary: Bool
    var legendaryId: Int  // -1 if none

    init(id: String, category: LotCategory, name: String, flavor: String,
         attrs: LotAttributes, details: [LotDetail], trueValue: Int,
         openingBid: Int, isLegendary: Bool, legendaryId: Int) {
        self.id = id
        self.category = category
        self.name = name
        self.flavor = flavor
        self.attrs = attrs
        self.details = details
        self.trueValue = trueValue
        self.openingBid = openingBid
        self.isLegendary = isLegendary
        self.legendaryId = legendaryId
    }

    enum CodingKeys: String, CodingKey {
        case id, category, name, flavor, attrs, details, trueValue, openingBid, isLegendary, legendaryId
    }

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        id = (try? c.decodeIfPresent(String.self, forKey: .id)) ?? UUID().uuidString
        category = (try? c.decodeIfPresent(LotCategory.self, forKey: .category)) ?? .curiosities
        name = (try? c.decodeIfPresent(String.self, forKey: .name)) ?? "Unknown Lot"
        flavor = (try? c.decodeIfPresent(String.self, forKey: .flavor)) ?? ""
        attrs = (try? c.decodeIfPresent(LotAttributes.self, forKey: .attrs))
            ?? LotAttributes(rarity: 1, era: 1, condition: 50, prestige: 1, demand: 1.0)
        details = (try? c.decodeIfPresent([LotDetail].self, forKey: .details)) ?? []
        trueValue = (try? c.decodeIfPresent(Int.self, forKey: .trueValue)) ?? 50
        openingBid = (try? c.decodeIfPresent(Int.self, forKey: .openingBid)) ?? 10
        isLegendary = (try? c.decodeIfPresent(Bool.self, forKey: .isLegendary)) ?? false
        legendaryId = (try? c.decodeIfPresent(Int.self, forKey: .legendaryId)) ?? -1
    }
}

// MARK: - AI personas

enum AIPersona: Int, Codable, CaseIterable {
    case curator = 0
    case flipper = 1
    case sentimental = 2
    case hawk = 3
    case rival = 4

    var title: String {
        switch self {
        case .curator: return "Museum Curator"
        case .flipper: return "Flipper"
        case .sentimental: return "Sentimental Collector"
        case .hawk: return "Bargain Hawk"
        case .rival: return "Rival Dealer"
        }
    }
}

// MARK: - Buyer offers

struct BuyerOffer: Codable, Identifiable, Equatable {
    var id: String
    var amount: Int
    var buyerName: String

    init(id: String, amount: Int, buyerName: String) {
        self.id = id
        self.amount = amount
        self.buyerName = buyerName
    }

    enum CodingKeys: String, CodingKey { case id, amount, buyerName }

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        id = (try? c.decodeIfPresent(String.self, forKey: .id)) ?? UUID().uuidString
        amount = (try? c.decodeIfPresent(Int.self, forKey: .amount)) ?? 0
        buyerName = (try? c.decodeIfPresent(String.self, forKey: .buyerName)) ?? "A private buyer"
    }
}

// MARK: - Owned item

struct OwnedItem: Codable, Identifiable, Equatable {
    var id: String
    var lot: Lot
    var hammerPrice: Int
    var premiumPaid: Int
    var dayAcquired: Int
    var listed: Bool
    var askPrice: Int
    var saleBase: Int          // resale anchor value (true value, +Restorer's Kit bonus)
    var offers: [BuyerOffer]

    init(id: String, lot: Lot, hammerPrice: Int, premiumPaid: Int, dayAcquired: Int,
         listed: Bool, askPrice: Int, saleBase: Int, offers: [BuyerOffer]) {
        self.id = id
        self.lot = lot
        self.hammerPrice = hammerPrice
        self.premiumPaid = premiumPaid
        self.dayAcquired = dayAcquired
        self.listed = listed
        self.askPrice = askPrice
        self.saleBase = saleBase
        self.offers = offers
    }

    enum CodingKeys: String, CodingKey {
        case id, lot, hammerPrice, premiumPaid, dayAcquired, listed, askPrice, saleBase, offers
    }

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        let fallbackLot = Lot(id: UUID().uuidString, category: .curiosities, name: "Unknown Lot",
                              flavor: "", attrs: LotAttributes(rarity: 1, era: 1, condition: 50, prestige: 1, demand: 1.0),
                              details: [], trueValue: 50, openingBid: 10, isLegendary: false, legendaryId: -1)
        lot = (try? c.decodeIfPresent(Lot.self, forKey: .lot)) ?? fallbackLot
        id = (try? c.decodeIfPresent(String.self, forKey: .id)) ?? lot.id
        hammerPrice = (try? c.decodeIfPresent(Int.self, forKey: .hammerPrice)) ?? 0
        premiumPaid = (try? c.decodeIfPresent(Int.self, forKey: .premiumPaid)) ?? 0
        dayAcquired = (try? c.decodeIfPresent(Int.self, forKey: .dayAcquired)) ?? 1
        listed = (try? c.decodeIfPresent(Bool.self, forKey: .listed)) ?? false
        askPrice = (try? c.decodeIfPresent(Int.self, forKey: .askPrice)) ?? 0
        saleBase = (try? c.decodeIfPresent(Int.self, forKey: .saleBase)) ?? lot.trueValue
        offers = (try? c.decodeIfPresent([BuyerOffer].self, forKey: .offers)) ?? []
    }
}

// MARK: - Auction day state (persisted so a day survives app relaunch)

struct LotResult: Codable, Identifiable, Equatable {
    var id: String            // lot id
    var winner: Int           // -1 player, >=0 AI index, -2 passed (unsold)
    var winnerName: String
    var hammer: Int
    var premium: Int          // paid by player if winner == -1

    init(id: String, winner: Int, winnerName: String, hammer: Int, premium: Int) {
        self.id = id
        self.winner = winner
        self.winnerName = winnerName
        self.hammer = hammer
        self.premium = premium
    }

    enum CodingKeys: String, CodingKey { case id, winner, winnerName, hammer, premium }

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        id = (try? c.decodeIfPresent(String.self, forKey: .id)) ?? ""
        winner = (try? c.decodeIfPresent(Int.self, forKey: .winner)) ?? -2
        winnerName = (try? c.decodeIfPresent(String.self, forKey: .winnerName)) ?? ""
        hammer = (try? c.decodeIfPresent(Int.self, forKey: .hammer)) ?? 0
        premium = (try? c.decodeIfPresent(Int.self, forKey: .premium)) ?? 0
    }
}

struct ActiveDay: Codable, Equatable {
    var venueId: Int
    var seed: UInt64
    var isDaily: Bool
    var lots: [Lot]
    var estimates: [String: Int]   // lot id -> player estimate
    var lotIndex: Int              // next lot to be auctioned
    var results: [LotResult]
    var aiPersonas: [Int]          // AIPersona raw values
    var aiNames: [String]
    var aiBudgets: [Int]           // remaining budget per AI for this day
    var favoriteCategories: [Int]  // sentimental collector's categories today
    var playerWonLast: Bool
    var stage: Int                 // 0 = preview, 1 = auction in progress

    init(venueId: Int, seed: UInt64, isDaily: Bool, lots: [Lot], estimates: [String: Int],
         lotIndex: Int, results: [LotResult], aiPersonas: [Int], aiNames: [String],
         aiBudgets: [Int], favoriteCategories: [Int], playerWonLast: Bool, stage: Int) {
        self.venueId = venueId
        self.seed = seed
        self.isDaily = isDaily
        self.lots = lots
        self.estimates = estimates
        self.lotIndex = lotIndex
        self.results = results
        self.aiPersonas = aiPersonas
        self.aiNames = aiNames
        self.aiBudgets = aiBudgets
        self.favoriteCategories = favoriteCategories
        self.playerWonLast = playerWonLast
        self.stage = stage
    }

    enum CodingKeys: String, CodingKey {
        case venueId, seed, isDaily, lots, estimates, lotIndex, results
        case aiPersonas, aiNames, aiBudgets, favoriteCategories, playerWonLast, stage
    }

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        venueId = (try? c.decodeIfPresent(Int.self, forKey: .venueId)) ?? 0
        seed = (try? c.decodeIfPresent(UInt64.self, forKey: .seed)) ?? 1
        isDaily = (try? c.decodeIfPresent(Bool.self, forKey: .isDaily)) ?? false
        lots = (try? c.decodeIfPresent([Lot].self, forKey: .lots)) ?? []
        estimates = (try? c.decodeIfPresent([String: Int].self, forKey: .estimates)) ?? [:]
        lotIndex = (try? c.decodeIfPresent(Int.self, forKey: .lotIndex)) ?? 0
        results = (try? c.decodeIfPresent([LotResult].self, forKey: .results)) ?? []
        aiPersonas = (try? c.decodeIfPresent([Int].self, forKey: .aiPersonas)) ?? []
        aiNames = (try? c.decodeIfPresent([String].self, forKey: .aiNames)) ?? []
        aiBudgets = (try? c.decodeIfPresent([Int].self, forKey: .aiBudgets)) ?? []
        favoriteCategories = (try? c.decodeIfPresent([Int].self, forKey: .favoriteCategories)) ?? []
        playerWonLast = (try? c.decodeIfPresent(Bool.self, forKey: .playerWonLast)) ?? false
        stage = (try? c.decodeIfPresent(Int.self, forKey: .stage)) ?? 0
    }
}

// MARK: - Game state root

struct GameState: Codable {
    var gameSeed: UInt64
    var bankroll: Int
    var day: Int
    var lifetimeProfit: Int
    var activeDay: ActiveDay?
    var inventory: [OwnedItem]
    var perksOwned: [Int]
    var achievementsUnlocked: [String]
    var legendariesFound: [Int]
    var categoriesAcquired: [Int]
    var lotsWon: Int
    var lotsContested: Int
    var itemsSold: Int
    var bestFlipProfit: Int
    var bestFlipName: String
    var biggestWinValue: Int
    var appraisalCount: Int
    var appraisalSharpCount: Int
    var appraisalAccuracySum: Double
    var netWorthHistory: [Int]
    var dailyLastPlayed: String   // "yyyy-MM-dd" of last daily auction attempt
    var dailyStreak: Int
    var dailyBestScore: Int
    var dailyPlayedCount: Int
    var patientSaleDone: Bool
    var soundOn: Bool
    var hapticsOn: Bool
    var onboardingDone: Bool

    init() {
        gameSeed = auaMixSeed([UInt64(Date().timeIntervalSince1970 * 1000), 0xA77C]) | 1
        bankroll = 500
        day = 1
        lifetimeProfit = 0
        activeDay = nil
        inventory = []
        perksOwned = []
        achievementsUnlocked = []
        legendariesFound = []
        categoriesAcquired = []
        lotsWon = 0
        lotsContested = 0
        itemsSold = 0
        bestFlipProfit = 0
        bestFlipName = ""
        biggestWinValue = 0
        appraisalCount = 0
        appraisalSharpCount = 0
        appraisalAccuracySum = 0
        netWorthHistory = [500]
        dailyLastPlayed = ""
        dailyStreak = 0
        dailyBestScore = 0
        dailyPlayedCount = 0
        patientSaleDone = false
        soundOn = true
        hapticsOn = true
        onboardingDone = false
    }

    enum CodingKeys: String, CodingKey {
        case gameSeed, bankroll, day, lifetimeProfit, activeDay, inventory
        case perksOwned, achievementsUnlocked, legendariesFound, categoriesAcquired
        case lotsWon, lotsContested, itemsSold, bestFlipProfit, bestFlipName, biggestWinValue
        case appraisalCount, appraisalSharpCount, appraisalAccuracySum, netWorthHistory
        case dailyLastPlayed, dailyStreak, dailyBestScore, dailyPlayedCount
        case patientSaleDone, soundOn, hapticsOn, onboardingDone
    }

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        let fresh = GameState()
        gameSeed = (try? c.decodeIfPresent(UInt64.self, forKey: .gameSeed)) ?? fresh.gameSeed
        bankroll = (try? c.decodeIfPresent(Int.self, forKey: .bankroll)) ?? 500
        day = (try? c.decodeIfPresent(Int.self, forKey: .day)) ?? 1
        lifetimeProfit = (try? c.decodeIfPresent(Int.self, forKey: .lifetimeProfit)) ?? 0
        activeDay = (try? c.decodeIfPresent(ActiveDay.self, forKey: .activeDay)) ?? nil
        inventory = (try? c.decodeIfPresent([OwnedItem].self, forKey: .inventory)) ?? []
        perksOwned = (try? c.decodeIfPresent([Int].self, forKey: .perksOwned)) ?? []
        achievementsUnlocked = (try? c.decodeIfPresent([String].self, forKey: .achievementsUnlocked)) ?? []
        legendariesFound = (try? c.decodeIfPresent([Int].self, forKey: .legendariesFound)) ?? []
        categoriesAcquired = (try? c.decodeIfPresent([Int].self, forKey: .categoriesAcquired)) ?? []
        lotsWon = (try? c.decodeIfPresent(Int.self, forKey: .lotsWon)) ?? 0
        lotsContested = (try? c.decodeIfPresent(Int.self, forKey: .lotsContested)) ?? 0
        itemsSold = (try? c.decodeIfPresent(Int.self, forKey: .itemsSold)) ?? 0
        bestFlipProfit = (try? c.decodeIfPresent(Int.self, forKey: .bestFlipProfit)) ?? 0
        bestFlipName = (try? c.decodeIfPresent(String.self, forKey: .bestFlipName)) ?? ""
        biggestWinValue = (try? c.decodeIfPresent(Int.self, forKey: .biggestWinValue)) ?? 0
        appraisalCount = (try? c.decodeIfPresent(Int.self, forKey: .appraisalCount)) ?? 0
        appraisalSharpCount = (try? c.decodeIfPresent(Int.self, forKey: .appraisalSharpCount)) ?? 0
        appraisalAccuracySum = (try? c.decodeIfPresent(Double.self, forKey: .appraisalAccuracySum)) ?? 0
        netWorthHistory = (try? c.decodeIfPresent([Int].self, forKey: .netWorthHistory)) ?? [500]
        dailyLastPlayed = (try? c.decodeIfPresent(String.self, forKey: .dailyLastPlayed)) ?? ""
        dailyStreak = (try? c.decodeIfPresent(Int.self, forKey: .dailyStreak)) ?? 0
        dailyBestScore = (try? c.decodeIfPresent(Int.self, forKey: .dailyBestScore)) ?? 0
        dailyPlayedCount = (try? c.decodeIfPresent(Int.self, forKey: .dailyPlayedCount)) ?? 0
        patientSaleDone = (try? c.decodeIfPresent(Bool.self, forKey: .patientSaleDone)) ?? false
        soundOn = (try? c.decodeIfPresent(Bool.self, forKey: .soundOn)) ?? true
        hapticsOn = (try? c.decodeIfPresent(Bool.self, forKey: .hapticsOn)) ?? true
        onboardingDone = (try? c.decodeIfPresent(Bool.self, forKey: .onboardingDone)) ?? false
    }
}

// MARK: - Money formatting

func auaMoney(_ v: Int) -> String {
    let negative = v < 0
    var digits = String(abs(v))
    var grouped = ""
    while digits.count > 3 {
        let cut = digits.index(digits.endIndex, offsetBy: -3)
        grouped = "," + String(digits[cut...]) + grouped
        digits = String(digits[..<cut])
    }
    grouped = digits + grouped
    return (negative ? "-$" : "$") + grouped
}
