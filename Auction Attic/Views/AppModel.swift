import SwiftUI
import Foundation

// MARK: - Day summary passed to the results screen

struct DaySummary {
    var venueName: String
    var isDaily: Bool
    var lotsWonToday: Int
    var spentToday: Int
    var paperProfit: Int        // sum of (true value - cost) for wins
    var sharpCount: Int
    var estimatedCount: Int
    var sharpBonus: Int
    var dailyScore: Int
    var dailyStreak: Int
    var results: [LotResult]
    var lots: [Lot]
    var estimates: [String: Int]
}

// MARK: - Store

final class AtticStore: ObservableObject {

    static let storageKey = "aua.state"

    @Published var state: GameState
    @Published var toast: String? = nil

    private var toastQueue: [String] = []
    private var toastShowing = false

    init() {
        if let data = UserDefaults.standard.data(forKey: Self.storageKey),
           let decoded = try? JSONDecoder().decode(GameState.self, from: data) {
            state = decoded
        } else {
            state = GameState()
        }
    }

    func save() {
        if let data = try? JSONEncoder().encode(state) {
            UserDefaults.standard.set(data, forKey: Self.storageKey)
        }
    }

    // MARK: - Derived

    var repTier: Int { ContentLibrary.repTier(lifetimeProfit: state.lifetimeProfit) }
    var repTierName: String { ContentLibrary.repTierNames[repTier] }

    func venueUnlocked(_ v: Venue) -> Bool { repTier >= v.repTierRequired }

    var netWorth: Int {
        state.bankroll + state.inventory.reduce(0) { $0 + $1.hammerPrice }
    }

    func hasPerk(_ id: Int) -> Bool { state.perksOwned.contains(id) }

    func premiumRate(for venue: Venue) -> Double {
        hasPerk(2) ? venue.premiumRate * 0.8 : venue.premiumRate
    }

    // MARK: - Daily auction helpers

    static func dateStamp(_ date: Date = Date()) -> String {
        let f = DateFormatter()
        f.locale = Locale(identifier: "en_US_POSIX")
        f.dateFormat = "yyyy-MM-dd"
        return f.string(from: date)
    }

    var dailyAvailable: Bool {
        state.dailyLastPlayed != Self.dateStamp() && state.activeDay == nil
    }

    var dailyVenue: Venue {
        let unlocked = ContentLibrary.venues.filter { venueUnlocked($0) }
        return unlocked.last ?? ContentLibrary.venues[0]
    }

    // MARK: - Day flow

    func startDay(venue: Venue, daily: Bool) {
        guard state.activeDay == nil else { return }
        let seed: UInt64
        if daily {
            seed = auaMixSeed([auaStableHash("aua-daily-" + Self.dateStamp()), UInt64(venue.id)])
        } else {
            seed = auaMixSeed([state.gameSeed, UInt64(state.day), UInt64(venue.id), 0xDA7])
        }
        let lots = LotGenerator.catalog(venue: venue, seed: seed)
        let setup = LotGenerator.daySetup(venue: venue, seed: seed)
        state.activeDay = ActiveDay(
            venueId: venue.id, seed: seed, isDaily: daily, lots: lots, estimates: [:],
            lotIndex: 0, results: [], aiPersonas: setup.personas.map { $0.rawValue },
            aiNames: setup.names, aiBudgets: setup.budgets,
            favoriteCategories: setup.favoriteCategories, playerWonLast: false, stage: 0)
        if daily {
            // The attempt is spent once the catalog is drawn.
            let today = Self.dateStamp()
            let yesterday = Self.dateStamp(Date(timeIntervalSinceNow: -86_400))
            state.dailyStreak = state.dailyLastPlayed == yesterday ? state.dailyStreak + 1 : 1
            state.dailyLastPlayed = today
            state.dailyPlayedCount += 1
        }
        save()
    }

    func setEstimate(lotId: String, value: Int) {
        guard var day = state.activeDay else { return }
        day.estimates[lotId] = value
        state.activeDay = day
        save()
    }

    func markAuctionStage() {
        guard var day = state.activeDay else { return }
        day.stage = 1
        state.activeDay = day
        save()
    }

    var activeVenue: Venue? {
        guard let day = state.activeDay else { return nil }
        return ContentLibrary.venues[min(day.venueId, ContentLibrary.venues.count - 1)]
    }

    /// Apply a finished lot engine to the game state. Returns the result row.
    @discardableResult
    func applyLotResult(engine: LotAuctionEngine) -> LotResult {
        guard var day = state.activeDay, let venue = activeVenue else {
            return LotResult(id: engine.lot.id, winner: -2, winnerName: "", hammer: 0, premium: 0)
        }
        let lot = engine.lot
        var result = LotResult(id: lot.id, winner: -2, winnerName: "", hammer: 0, premium: 0)
        if engine.phase == .sold {
            result.winner = engine.winnerIndex
            result.winnerName = engine.winnerName
            result.hammer = engine.currentBid
            if engine.soldToPlayer {
                result.premium = engine.playerPremium
                let cost = result.hammer + result.premium
                state.bankroll -= cost
                state.lotsWon += 1
                if cost * 2 < lot.trueValue { unlock("sniper") }
                state.biggestWinValue = max(state.biggestWinValue, lot.trueValue)
                if !state.categoriesAcquired.contains(lot.category.rawValue) {
                    state.categoriesAcquired.append(lot.category.rawValue)
                }
                if lot.isLegendary && !state.legendariesFound.contains(lot.legendaryId) {
                    state.legendariesFound.append(lot.legendaryId)
                }
                let saleBase = hasPerk(4) ? MarketEngine.restoredSaleBase(lot: lot) : lot.trueValue
                let item = OwnedItem(id: lot.id, lot: lot, hammerPrice: result.hammer,
                                     premiumPaid: result.premium, dayAcquired: state.day,
                                     listed: false, askPrice: saleBase, saleBase: saleBase,
                                     offers: [])
                state.inventory.append(item)
                day.playerWonLast = true
            } else {
                day.playerWonLast = false
                if result.winner >= 0 && result.winner < day.aiBudgets.count {
                    day.aiBudgets[result.winner] = max(0, day.aiBudgets[result.winner] - result.hammer)
                }
            }
        } else {
            day.playerWonLast = false
        }
        if engine.playerBidCount > 0 { state.lotsContested += 1 }
        day.results.append(result)
        day.lotIndex += 1
        state.activeDay = day
        _ = venue
        evaluateAchievements()
        save()
        return result
    }

    /// Ends the auction day: scores appraisals, pays bonuses, advances the calendar.
    func completeDay() -> DaySummary {
        guard let day = state.activeDay, let venue = activeVenue else {
            return DaySummary(venueName: "", isDaily: false, lotsWonToday: 0, spentToday: 0,
                              paperProfit: 0, sharpCount: 0, estimatedCount: 0, sharpBonus: 0,
                              dailyScore: 0, dailyStreak: 0, results: [], lots: [], estimates: [:])
        }
        var sharpCount = 0
        var estimatedCount = 0
        var bonus = 0
        for lot in day.lots {
            guard let est = day.estimates[lot.id], est > 0 else { continue }
            estimatedCount += 1
            let accuracy = abs(Double(est - lot.trueValue)) / Double(max(1, lot.trueValue))
            state.appraisalCount += 1
            state.appraisalAccuracySum += min(1.0, accuracy)
            if accuracy <= 0.15 {
                sharpCount += 1
                state.appraisalSharpCount += 1
                var b = max(5, Int(Double(lot.trueValue) * 0.03))
                if hasPerk(7) { b *= 2 }
                bonus += b
            }
        }
        state.bankroll += bonus
        if bonus > 0 { state.lifetimeProfit += bonus }

        var spent = 0
        var wonCount = 0
        var paper = 0
        for r in day.results where r.winner == -1 {
            wonCount += 1
            spent += r.hammer + r.premium
            if let lot = day.lots.first(where: { $0.id == r.id }) {
                paper += lot.trueValue - (r.hammer + r.premium)
            }
        }

        var dailyScore = 0
        if day.isDaily {
            dailyScore = paper + bonus
            state.dailyBestScore = max(state.dailyBestScore, dailyScore)
        }

        if estimatedCount == day.lots.count && sharpCount == estimatedCount && estimatedCount > 0 {
            unlock("perfect_preview")
        }
        if sharpCount > 0 { unlock("sharp_eye") }

        let summary = DaySummary(venueName: venue.name, isDaily: day.isDaily,
                                 lotsWonToday: wonCount, spentToday: spent, paperProfit: paper,
                                 sharpCount: sharpCount, estimatedCount: estimatedCount,
                                 sharpBonus: bonus, dailyScore: dailyScore,
                                 dailyStreak: state.dailyStreak,
                                 results: day.results, lots: day.lots, estimates: day.estimates)
        state.activeDay = nil
        advanceDayInternals()
        evaluateAchievements()
        save()
        return summary
    }

    /// Abandon the current day from the preview stage (before any hammer falls).
    func abandonDay() {
        guard let day = state.activeDay, day.lotIndex == 0, day.stage == 0 else { return }
        state.activeDay = nil
        save()
    }

    // MARK: - Calendar / shop day

    /// A rest day: the shop trades, fees are charged, offers refresh.
    func restDay() {
        guard state.activeDay == nil else { return }
        advanceDayInternals()
        evaluateAchievements()
        save()
    }

    private func advanceDayInternals() {
        state.day += 1
        var fees = 0
        for idx in state.inventory.indices {
            if state.inventory[idx].listed {
                if !hasPerk(5) { fees += MarketEngine.shelfFeePerItem }
                state.inventory[idx].offers = MarketEngine.dailyOffers(
                    item: state.inventory[idx], day: state.day, gameSeed: state.gameSeed,
                    repTier: repTier, silverTongue: hasPerk(3))
            } else {
                state.inventory[idx].offers = []
            }
        }
        state.bankroll -= fees
        state.netWorthHistory.append(netWorth)
        if state.netWorthHistory.count > 200 {
            state.netWorthHistory.removeFirst(state.netWorthHistory.count - 200)
        }
    }

    // MARK: - Shop

    func setAsk(itemId: String, price: Int) {
        guard let idx = state.inventory.firstIndex(where: { $0.id == itemId }) else { return }
        state.inventory[idx].askPrice = max(1, price)
        save()
    }

    func setListed(itemId: String, listed: Bool) {
        guard let idx = state.inventory.firstIndex(where: { $0.id == itemId }) else { return }
        state.inventory[idx].listed = listed
        if !listed { state.inventory[idx].offers = [] }
        save()
    }

    func acceptOffer(itemId: String, offer: BuyerOffer) {
        guard let idx = state.inventory.firstIndex(where: { $0.id == itemId }) else { return }
        let item = state.inventory[idx]
        guard item.offers.contains(offer) else { return }
        let fee = MarketEngine.saleFee(on: offer.amount)
        let net = offer.amount - fee
        let cost = item.hammerPrice + item.premiumPaid
        let profit = net - cost
        state.bankroll += net
        state.itemsSold += 1
        if profit > 0 {
            state.lifetimeProfit += profit
            unlock("first_flip")
        }
        if profit > state.bestFlipProfit {
            state.bestFlipProfit = profit
            state.bestFlipName = item.lot.name
        }
        if net >= cost * 2 && cost > 0 { unlock("double_up") }
        if state.day - item.dayAcquired >= 5 {
            state.patientSaleDone = true
            unlock("patient_seller")
        }
        state.inventory.remove(at: idx)
        FX.cash(state.soundOn)
        FX.thump(state.hapticsOn)
        evaluateAchievements()
        save()
    }

    // MARK: - Perks

    func buyPerk(_ id: Int) {
        guard !hasPerk(id), let def = ContentLibrary.perks.first(where: { $0.id == id }),
              state.bankroll >= def.price else { return }
        state.bankroll -= def.price
        state.perksOwned.append(id)
        FX.cash(state.soundOn)
        FX.thump(state.hapticsOn)
        evaluateAchievements()
        save()
    }

    // MARK: - Achievements

    func unlock(_ id: String) {
        guard !state.achievementsUnlocked.contains(id),
              ContentLibrary.achievements.contains(where: { $0.id == id }) else { return }
        state.achievementsUnlocked.append(id)
        if let def = ContentLibrary.achievements.first(where: { $0.id == id }) {
            enqueueToast("Achievement: \(def.name)")
        }
        FX.win(state.soundOn)
        save()
    }

    func evaluateAchievements() {
        if state.lotsWon >= 1 { unlock("first_hammer") }
        if state.lotsWon >= 100 { unlock("hundred_hammers") }
        if state.itemsSold >= 25 { unlock("shopkeeper") }
        if state.categoriesAcquired.count >= 12 { unlock("full_house") }
        if state.biggestWinValue >= 5_000 { unlock("big_fish") }
        if state.bankroll >= 10_000 { unlock("rich_10k") }
        if state.bankroll >= 50_000 { unlock("rich_50k") }
        let tier = repTier
        if tier >= 1 { unlock("venue_1") }
        if tier >= 2 { unlock("venue_2") }
        if tier >= 3 { unlock("venue_3") }
        if tier >= 4 { unlock("venue_4") }
        let legends = state.legendariesFound.count
        if legends >= 1 { unlock("legend_1") }
        if legends >= 3 { unlock("legend_3") }
        if legends >= 12 { unlock("legend_12") }
        if legends >= 24 { unlock("legend_24") }
        if state.dailyStreak >= 3 { unlock("streak_3") }
        if state.dailyStreak >= 7 { unlock("streak_7") }
        if state.perksOwned.count >= ContentLibrary.perks.count { unlock("scholar") }
    }

    // MARK: - Toasts

    private func enqueueToast(_ text: String) {
        toastQueue.append(text)
        pumpToast()
    }

    private func pumpToast() {
        guard !toastShowing, !toastQueue.isEmpty else { return }
        toastShowing = true
        toast = toastQueue.removeFirst()
        DispatchQueue.main.asyncAfter(deadline: .now() + 2.6) { [weak self] in
            self?.toast = nil
            self?.toastShowing = false
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.35) {
                self?.pumpToast()
            }
        }
    }

    // MARK: - Reset

    func resetProgress() {
        let defaults = UserDefaults.standard
        for key in defaults.dictionaryRepresentation().keys where key.hasPrefix("aua.") {
            defaults.removeObject(forKey: key)
        }
        state = GameState()
        state.onboardingDone = true
        save()
    }
}
