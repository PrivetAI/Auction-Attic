import Foundation

// MARK: - Auction phases

enum AuctionPhase: Int {
    case running
    case goingOnce
    case goingTwice
    case sold
    case passed
}

struct AuctionEvent: Identifiable, Equatable {
    let id: Int
    let text: String
    let actor: Int   // -1 player, >=0 AI index, -2 auctioneer
}

/// Turn-based single-lot auction engine. Driven by a UI Timer in the app and
/// a plain loop in the headless validator. Fully deterministic for a seed.
final class LotAuctionEngine {

    struct AIState {
        let persona: AIPersona
        let name: String
        let valuation: Int
        let cap: Int
        let budget: Int
        var active: Bool
        var paddleRaised: Bool
    }

    let lot: Lot
    let premiumRate: Double
    let playerBankroll: Int

    private var rng: SplitMix64
    private(set) var ais: [AIState]
    private(set) var phase: AuctionPhase = .running
    private(set) var currentBid: Int = 0
    private(set) var leader: Int = -2          // -2 none, -1 player, >=0 AI index
    private(set) var playerHolds: Int = 0
    private(set) var playerActive: Bool = true
    private(set) var awaitingPlayer: Bool = false
    private(set) var playerBidCount: Int = 0
    private(set) var events: [AuctionEvent] = []
    private var eventSerial: Int = 0
    private var turnOrder: [Int]
    private var turnIdx: Int = 0
    private var declined = Set<Int>()

    init(lot: Lot, personas: [AIPersona], names: [String], budgets: [Int],
         favoriteCategories: [Int], playerWonLast: Bool, premiumRate: Double,
         playerBankroll: Int, seed: UInt64) {
        self.lot = lot
        self.premiumRate = premiumRate
        self.playerBankroll = playerBankroll
        var r = SplitMix64(seed: auaMixSeed([seed, auaStableHash(lot.id)]))
        var states: [AIState] = []
        for (i, persona) in personas.enumerated() {
            let noise = r.double(in: 0.85...1.15)
            let valuation = max(1, Int(Double(lot.trueValue) * noise))
            var capMult: Double
            var active = true
            switch persona {
            case .curator:
                if lot.attrs.rarity >= 4 {
                    capMult = r.double(in: 1.0...1.2)
                } else {
                    capMult = 0.0
                    active = false // sits out common lots entirely
                }
            case .flipper:
                capMult = 0.7
            case .sentimental:
                capMult = favoriteCategories.contains(lot.category.rawValue)
                    ? r.double(in: 1.05...1.3) : 0.55
            case .hawk:
                capMult = r.double(in: 0.45...0.6)
            case .rival:
                capMult = r.double(in: 0.85...1.05) * (playerWonLast ? 1.05 : 1.0)
            }
            let budget = i < budgets.count ? budgets[i] : 0
            let cap = Int(Double(valuation) * capMult)
            if cap < lot.openingBid || budget < lot.openingBid { active = false }
            states.append(AIState(persona: persona, name: i < names.count ? names[i] : persona.title,
                                  valuation: valuation, cap: cap, budget: budget,
                                  active: active, paddleRaised: false))
        }
        self.ais = states
        // AIs take turns, player slot last in rotation.
        self.turnOrder = Array(0..<states.count) + [-1]
        self.rng = r
        emit("Lot up: \(lot.name). The auctioneer asks \(auaMoney(lot.openingBid)).", actor: -2)
    }

    // MARK: - Derived

    static func increment(after bid: Int) -> Int {
        if bid < 100 { return 10 }
        if bid < 250 { return 25 }
        if bid < 1_000 { return 50 }
        if bid < 2_500 { return 100 }
        if bid < 10_000 { return 250 }
        return 500
    }

    var askPrice: Int {
        leader == -2 ? lot.openingBid : currentBid + Self.increment(after: currentBid)
    }

    var isFinished: Bool { phase == .sold || phase == .passed }

    var playerCanAffordAsk: Bool {
        let total = Double(askPrice) * (1.0 + premiumRate)
        return Int(total.rounded()) <= playerBankroll
    }

    /// Ledger perk: mood string for an AI at the current ask.
    func tell(for i: Int) -> String {
        let ai = ais[i]
        if !ai.active { return "paddle down" }
        if leader == i { return "holding the lead" }
        let limit = min(ai.cap, ai.budget)
        if limit <= 0 { return "paddle down" }
        let ratio = Double(askPrice) / Double(limit)
        if ratio > 1.0 { return "shaking their head" }
        if ratio > 0.8 { return "sweating at this price" }
        if ratio > 0.5 { return "weighing it carefully" }
        return "leaning in, keen"
    }

    private func emit(_ text: String, actor: Int) {
        eventSerial += 1
        events.append(AuctionEvent(id: eventSerial, text: text, actor: actor))
        if events.count > 60 { events.removeFirst(events.count - 60) }
    }

    private func activeParticipants() -> Set<Int> {
        var set = Set<Int>()
        for (i, ai) in ais.enumerated() where ai.active { set.insert(i) }
        if playerActive { set.insert(-1) }
        return set
    }

    // MARK: - Bidding

    private func performBid(actor: Int) {
        let price = askPrice
        currentBid = price
        leader = actor
        declined.removeAll()
        for i in ais.indices { ais[i].paddleRaised = (i == actor) }
        if actor == -1 {
            playerBidCount += 1
            emit("You raise your paddle: \(auaMoney(price)).", actor: -1)
        } else {
            emit("\(ais[actor].name) bids \(auaMoney(price)).", actor: actor)
        }
        phase = .running
    }

    private func aiWantsToBid(_ i: Int) -> Bool {
        let ai = ais[i]
        let ask = askPrice
        guard ai.active, leader != i, ask <= ai.cap, ask <= ai.budget else { return false }
        let base: Double
        switch ai.persona {
        case .curator: base = 0.92
        case .flipper: base = 0.88
        case .sentimental: base = 0.85
        case .hawk: base = 0.6
        case .rival: base = 0.9
        }
        let pressure = Double(ask) / Double(max(1, ai.cap))
        let p = min(0.95, max(0.2, base * (1.15 - 0.45 * pressure)))
        return rng.chance(p)
    }

    private func checkStall() {
        let active = activeParticipants()
        if leader == -2 {
            if active.isEmpty || declined.isSuperset(of: active) {
                phase = .passed
                emit("No takers — the lot is passed.", actor: -2)
            }
        } else {
            var required = active
            required.remove(leader)
            if required.isEmpty || declined.isSuperset(of: required) {
                phase = .goingOnce
                emit("Going once…", actor: -2)
            }
        }
    }

    private func snipeCandidate() -> Int? {
        for (i, ai) in ais.enumerated() {
            guard ai.active, leader != i, askPrice <= ai.cap, askPrice <= ai.budget else { continue }
            let p: Double
            switch ai.persona {
            case .hawk: p = 0.45
            case .rival: p = 0.3
            case .sentimental: p = 0.15
            default: p = 0.05
            }
            if rng.chance(p) { return i }
        }
        return nil
    }

    /// Advance one step. Safe to call repeatedly; does nothing while waiting
    /// for the player or after the lot has finished.
    func tick() {
        guard !isFinished, !awaitingPlayer else { return }
        switch phase {
        case .goingOnce, .goingTwice:
            if let sniper = snipeCandidate() {
                performBid(actor: sniper)
                return
            }
            if phase == .goingOnce {
                phase = .goingTwice
                emit("Going twice…", actor: -2)
            } else {
                phase = .sold
                if leader == -1 {
                    emit("SOLD to you for \(auaMoney(currentBid))!", actor: -2)
                } else if leader >= 0 {
                    emit("SOLD to \(ais[leader].name) for \(auaMoney(currentBid)).", actor: -2)
                } else {
                    phase = .passed
                    emit("The lot is passed.", actor: -2)
                }
            }
        case .running:
            let actor = turnOrder[turnIdx]
            turnIdx = (turnIdx + 1) % turnOrder.count
            if actor == -1 {
                if !playerActive || leader == -1 {
                    checkStall()
                    return
                }
                awaitingPlayer = true
                return
            }
            guard ais[actor].active, leader != actor else {
                checkStall()
                return
            }
            if aiWantsToBid(actor) {
                performBid(actor: actor)
            } else {
                let ask = askPrice
                if ask > ais[actor].cap || ask > ais[actor].budget {
                    ais[actor].active = false
                    ais[actor].paddleRaised = false
                    emit("\(ais[actor].name) is out.", actor: actor)
                }
                declined.insert(actor)
                checkStall()
            }
        case .sold, .passed:
            break
        }
    }

    /// Player raises the paddle. Allowed on their turn or as a jump-in during
    /// going-once / going-twice. Returns false if not allowed / can't afford.
    @discardableResult
    func playerBid() -> Bool {
        guard !isFinished, playerActive, leader != -1 else { return false }
        guard awaitingPlayer || phase == .goingOnce || phase == .goingTwice else { return false }
        guard playerCanAffordAsk else { return false }
        performBid(actor: -1)
        awaitingPlayer = false
        return true
    }

    /// Player declines the current ask. Two holds and they are out of the lot.
    func playerHold() {
        guard awaitingPlayer else { return }
        awaitingPlayer = false
        playerHolds += 1
        declined.insert(-1)
        if playerHolds >= 2 && leader != -1 {
            playerActive = false
            emit("You lower your paddle and sit this one out.", actor: -1)
        } else {
            emit("You hold for now.", actor: -1)
        }
        checkStall()
    }

    /// Result accessors once finished.
    var soldToPlayer: Bool { phase == .sold && leader == -1 }
    var winnerIndex: Int { phase == .sold ? leader : -2 }
    var winnerName: String {
        if phase != .sold { return "" }
        if leader == -1 { return "You" }
        if leader >= 0 { return ais[leader].name }
        return ""
    }
    var playerPremium: Int {
        guard soldToPlayer else { return 0 }
        return Int((Double(currentBid) * premiumRate).rounded())
    }
}
