import Foundation

// MARK: - Venues

struct Venue: Identifiable {
    let id: Int
    let name: String
    let subtitle: String
    let minValue: Int
    let maxValue: Int
    let baseValue: Int        // scale anchor for the value formula
    let premiumRate: Double   // buyer's premium the player pays on wins
    let repTierRequired: Int  // reputation tier index needed to enter
    let hasRival: Bool
    let lotCount: ClosedRange<Int>
}

enum ContentLibrary {

    static let venues: [Venue] = [
        Venue(id: 0, name: "Village Hall", subtitle: "Folding chairs, strong tea, honest junk.",
              minValue: 30, maxValue: 600, baseValue: 45, premiumRate: 0.06, repTierRequired: 0, hasRival: false, lotCount: 6...8),
        Venue(id: 1, name: "Rivertown Rooms", subtitle: "A converted mill with a sharp-eyed crowd.",
              minValue: 80, maxValue: 1_500, baseValue: 110, premiumRate: 0.07, repTierRequired: 1, hasRival: false, lotCount: 6...9),
        Venue(id: 2, name: "City Salerooms", subtitle: "Catalogued sales, gloved porters, real money.",
              minValue: 200, maxValue: 4_000, baseValue: 280, premiumRate: 0.08, repTierRequired: 2, hasRival: true, lotCount: 7...9),
        Venue(id: 3, name: "Heritage House", subtitle: "Estate consignments behind wrought-iron gates.",
              minValue: 500, maxValue: 10_000, baseValue: 700, premiumRate: 0.09, repTierRequired: 3, hasRival: true, lotCount: 7...9),
        Venue(id: 4, name: "Grand Metropolitan", subtitle: "The velvet rostrum where legends change hands.",
              minValue: 1_200, maxValue: 25_000, baseValue: 1_700, premiumRate: 0.10, repTierRequired: 4, hasRival: true, lotCount: 8...9)
    ]

    // MARK: - Reputation tiers

    static let repTierNames = [
        "Estate Rookie", "Flea Market Regular", "Saleroom Dealer",
        "Gallery Consigner", "Master Appraiser", "Auction Legend"
    ]
    static let repTierThresholds = [0, 750, 2_500, 8_000, 25_000, 75_000]

    static func repTier(lifetimeProfit: Int) -> Int {
        var tier = 0
        for (i, t) in repTierThresholds.enumerated() where lifetimeProfit >= t { tier = i }
        return tier
    }

    // MARK: - Category info

    struct CategoryInfo {
        let name: String
        let nouns: [String]
        let makersLow: [String]
        let makersMid: [String]
        let makersHigh: [String]
        let materialsLow: [String]
        let materialsMid: [String]
        let materialsHigh: [String]
        let damagePoor: String
        let damageWorn: String
    }

    static let categories: [CategoryInfo] = [
        CategoryInfo(name: "Clocks & Watches",
                     nouns: ["Carriage Clock", "Mantel Clock", "Pocket Watch", "Regulator Wall Clock", "Skeleton Clock", "Alarm Clock"],
                     makersLow: ["T. Pemberton", "Croft & Co."],
                     makersMid: ["Halloway & Sons", "J. Ardmore"],
                     makersHigh: ["Vasseur of Geneva", "the Meridian Guild"],
                     materialsLow: ["spelter case", "pressed brass"],
                     materialsMid: ["oak case with brass dial", "nickel and enamel"],
                     materialsHigh: ["gilt bronze", "rose gold and porcelain"],
                     damagePoor: "The mainspring is snapped and the dial is badly foxed.",
                     damageWorn: "It ticks, but the escapement stutters and the glass is chipped."),
        CategoryInfo(name: "Porcelain",
                     nouns: ["Tea Service", "Vase", "Figurine", "Charger Plate", "Ginger Jar", "Tureen"],
                     makersLow: ["Dovewell Pottery", "Marsh Kilns"],
                     makersMid: ["Elmhurst Works", "Beaumont China"],
                     makersHigh: ["Konigsfeld Manufactory", "Villard et Fils"],
                     materialsLow: ["heavy earthenware", "tin-glazed clay"],
                     materialsMid: ["bone china", "salt-glazed stoneware"],
                     materialsHigh: ["eggshell porcelain", "pate-sur-pate porcelain"],
                     damagePoor: "A hairline crack runs across the glaze and the rim is chipped.",
                     damageWorn: "Crazing spiders the glaze; one handle has been reglued."),
        CategoryInfo(name: "Paintings",
                     nouns: ["Oil Landscape", "Portrait Miniature", "Still Life", "Harbor Scene", "Watercolor Study", "Pastoral Scene"],
                     makersLow: ["an unknown amateur hand", "a traveling limner"],
                     makersMid: ["E. Fairweather", "the Ashdown circle"],
                     makersHigh: ["Corvi the Elder", "Lisette Marchand"],
                     materialsLow: ["oil on board", "watercolor on card"],
                     materialsMid: ["oil on relined canvas", "gouache on vellum"],
                     materialsHigh: ["oil on oak panel", "tempera with gold leaf"],
                     damagePoor: "The canvas is torn at one corner and the varnish has gone nearly black.",
                     damageWorn: "Craquelure throughout, with scattered paint losses."),
        CategoryInfo(name: "Books & Maps",
                     nouns: ["Atlas", "Herbal Folio", "First Edition Novel", "Nautical Chart", "Almanac", "County Map"],
                     makersLow: ["a provincial printshop", "an unnamed binder"],
                     makersMid: ["Whitlock Press", "Cartographers' Row"],
                     makersHigh: ["the Aldermoor Press", "the Speculum Orbis workshop"],
                     materialsLow: ["cloth boards with foxed pages", "paper over thin card"],
                     materialsMid: ["half-leather binding", "hand-tinted plates"],
                     materialsHigh: ["full morocco with gilt edges", "vellum with silk ties"],
                     damagePoor: "The spine is detached and several plates are missing.",
                     damageWorn: "Heavy foxing throughout and a dampstained lower margin."),
        CategoryInfo(name: "Toys & Automata",
                     nouns: ["Tin Wind-Up Acrobat", "Rocking Horse", "Clockwork Bird", "Model Steam Engine", "Bisque Doll", "Toy Theatre"],
                     makersLow: ["Penny Toy Works", "an anonymous tinsmith"],
                     makersMid: ["Brightwheel Bros.", "Falkner & Grey"],
                     makersHigh: ["Maison Lumen", "the Automaton Atelier"],
                     materialsLow: ["lithographed tin", "painted pine"],
                     materialsMid: ["cast iron and tin", "bisque and kid leather"],
                     materialsHigh: ["hand-enameled brass", "silvered clockwork"],
                     damagePoor: "The mechanism is seized solid and the paint is mostly gone.",
                     damageWorn: "It winds, but limps through its routine; the litho is scratched."),
        CategoryInfo(name: "Silverware",
                     nouns: ["Candelabrum", "Tea Caddy", "Serving Ladle", "Salver", "Cruet Set", "Sugar Bowl"],
                     makersLow: ["an unmarked plater", "Bexley Platers"],
                     makersMid: ["Hartwell & Steele", "R. Quill"],
                     makersHigh: ["Argentum Row", "the Vane workshop"],
                     materialsLow: ["worn silver plate", "nickel silver"],
                     materialsMid: ["good-gauge sterling", "sterling with bone insulators"],
                     materialsHigh: ["heavy cast sterling", "silver-gilt"],
                     damagePoor: "The plate is worn through to base metal with several deep dents.",
                     damageWorn: "Scattered dents and a bent foot; an old solder repair to the handle."),
        CategoryInfo(name: "Cameras & Optics",
                     nouns: ["Folding Camera", "Brass Telescope", "Stereoscope", "Field Binoculars", "Plate Camera", "Magic Lantern"],
                     makersLow: ["Ocular Supply Co.", "an unbranded workshop"],
                     makersMid: ["Kestrel Optical", "Brandt & Vogel"],
                     makersHigh: ["Luminar Werke", "the Meridian Lens Co."],
                     materialsLow: ["bakelite and tin", "stamped steel"],
                     materialsMid: ["leather bellows with brass fittings", "lacquered brass"],
                     materialsHigh: ["polished brass and mahogany", "hand-ground crystal optics"],
                     damagePoor: "The lens is fogged with fungus and the shutter will not fire.",
                     damageWorn: "The bellows are pinholed at the corners and the focus is stiff."),
        CategoryInfo(name: "Radios & Phonographs",
                     nouns: ["Cathedral Radio", "Horn Phonograph", "Crystal Set", "Tabletop Wireless", "Portable Gramophone", "Cylinder Player"],
                     makersLow: ["Valley Wireless", "a home kit assembly"],
                     makersMid: ["Echo & Marsh", "Statler Radio Co."],
                     makersHigh: ["the Aurora Cabinet Works", "Voxhall Deluxe"],
                     materialsLow: ["painted plywood cabinet", "pressed cardboard horn"],
                     materialsMid: ["walnut veneer cabinet", "oak case with brass horn"],
                     materialsHigh: ["inlaid burled walnut", "morning-glory brass horn"],
                     damagePoor: "Silent; the coil is burnt out and the veneer is lifting.",
                     damageWorn: "It hums loudly and drifts; the grille cloth is torn."),
        CategoryInfo(name: "Jewelry",
                     nouns: ["Cameo Brooch", "Locket", "Signet Ring", "Paste Necklace", "Mourning Pendant", "Charm Bracelet"],
                     makersLow: ["an unmarked bench", "Fairing & Co."],
                     makersMid: ["Aldgate Jewellers", "M. Rosette"],
                     makersHigh: ["the House of Verlaine", "the Gilt Anchor atelier"],
                     materialsLow: ["rolled gold and glass paste", "pinchbeck"],
                     materialsMid: ["9k gold with seed pearls", "silver with garnets"],
                     materialsHigh: ["18k gold with old-cut stones", "platinum and enamel"],
                     damagePoor: "The clasp is broken and two stones are missing from the setting.",
                     damageWorn: "The setting is loose at one claw and the surface is heavily scratched."),
        CategoryInfo(name: "Furniture Miniatures",
                     nouns: ["Apprentice Chest", "Dollhouse Bureau", "Salesman's Sample Chair", "Miniature Longcase Clock", "Tiny Dresser", "Model Writing Desk"],
                     makersLow: ["a hobbyist's bench", "Splinterworks"],
                     makersMid: ["the Guild Apprentice tradition", "Toller & Finch"],
                     makersHigh: ["the Marquetry Room", "Atelier Petit"],
                     materialsLow: ["stained softwood", "plywood and tacks"],
                     materialsMid: ["oak with brass pulls", "dovetailed walnut"],
                     materialsHigh: ["mahogany with satinwood inlay", "ebonized pearwood"],
                     damagePoor: "A leg is snapped off and the veneer is peeling in sheets.",
                     damageWorn: "The joints wobble and one drawer front is split."),
        CategoryInfo(name: "Scientific Instruments",
                     nouns: ["Ship's Compass", "Barometer", "Microscope", "Orrery", "Surveyor's Level", "Sextant"],
                     makersLow: ["Dockside Instruments", "an unsigned maker"],
                     makersMid: ["Calder & Frome", "the Polaris Works"],
                     makersHigh: ["Regulus Instrument Co.", "Observatory Row"],
                     materialsLow: ["japanned tin", "aluminum and celluloid"],
                     materialsMid: ["lacquered brass, cased", "brass with silvered scale"],
                     materialsHigh: ["bronze with engraved silver", "gimballed brass and rosewood"],
                     damagePoor: "The needle is jammed and the silvering is almost entirely gone.",
                     damageWorn: "The optics are hazy and the vernier scale is bent."),
        CategoryInfo(name: "Curiosities",
                     nouns: ["Taxidermy Songbird Dome", "Fortune-Telling Machine Head", "Ship in a Bottle", "Memento Box", "Carved Coconut Flask", "Apothecary Chest"],
                     makersLow: ["origin unknown", "a sailor's handiwork"],
                     makersMid: ["the Wunderkammer trade", "Fairground Novelty Co."],
                     makersHigh: ["the Cabinet of Dr. Ostrander", "the Guildhall of Oddities"],
                     materialsLow: ["assorted found materials", "varnished plaster"],
                     materialsMid: ["glass dome on an ebonized base", "carved bone and brass"],
                     materialsHigh: ["silver mounts on exotic hardwood", "museum-grade casework"],
                     damagePoor: "Sun-bleached and shedding; the dome is cracked.",
                     damageWorn: "Worn and wobbly, with old tape repairs.")
    ]

    static func info(_ c: LotCategory) -> CategoryInfo { categories[c.rawValue] }

    // MARK: - Name adjectives by era bucket

    static let eraAdjectives: [[String]] = [
        ["Mid-Century", "Retro", "Atomic-Age"],
        ["Edwardian", "Art Deco", "Interwar"],
        ["Victorian", "Aesthetic-Period", "Gaslight-Era"],
        ["Georgian", "Regency", "Late-Baroque"]
    ]

    static let flavorLines = [
        "Pulled from the back of a shuttered shop, still wearing its dust.",
        "Consigned by a family that never asked what it was worth.",
        "It spent forty years on the same shelf, facing the window.",
        "The porters argued about who would carry it in.",
        "Catalogued in a hurry; the auctioneer suspects there is more to it.",
        "Found wrapped in newspaper from another decade.",
        "The consignor left before the viewing even opened.",
        "It smells faintly of cedar, lamp oil, and patience."
    ]

    // MARK: - Detail text pools (bucket-indexed; shared with the validator)

    static func detailPool(kind: DetailKind, bucket: Int, category: LotCategory) -> [String] {
        let info = ContentLibrary.info(category)
        switch kind {
        case .makersMark:
            let makers = bucket == 0 ? info.makersLow : (bucket == 1 ? info.makersMid : info.makersHigh)
            let suffix = bucket == 0 ? "little known outside the county."
                : (bucket == 1 ? "a respected name among collectors." : "a celebrated atelier; the mark alone draws paddles.")
            return makers.map { "Maker's mark: \($0) — \(suffix)" }
        case .dateStamp:
            let pools: [[String]] = [
                ["A date stamp reads 1962.", "Marked 'MADE 1957'.", "A 1974 retailer's sticker survives inside."],
                ["Dated 1923 on the base.", "A 1908 patent number is stamped near the hinge.", "Inscribed 'Christmas 1937'."],
                ["Circa 1870s, judging by the construction.", "An 1884 registration lozenge is present.", "Dated 1861 in period script."],
                ["Georgian era, circa 1800.", "Dated 1812 — the stamps place it firmly.", "Late 18th century, by every telltale."]
            ]
            return pools[min(3, max(0, bucket))]
        case .conditionReport:
            let generic: [[String]] = [
                ["Condition: poor — significant damage throughout.", "Barely holding together; a restoration project at best."],
                ["Condition: worn — honest wear with a few real faults.", "Shows hard use; serviceable but tired."],
                ["Condition: good — used but clearly cared for.", "Light wear consistent with age; no major faults."],
                ["Condition: fine — only minor blemishes under close inspection.", "Remarkably well kept, with only trivial wear."],
                ["Condition: pristine — as fresh as the day it was made.", "Museum-ready; scarcely a mark on it."]
            ]
            var pool = generic[min(4, max(0, bucket))]
            if bucket == 0 { pool.append(info.damagePoor) }
            if bucket == 1 { pool.append(info.damageWorn) }
            return pool
        case .provenance:
            let pools: [[String]] = [
                ["From a local house clearance; no paperwork.", "Bought as part of a mixed box lot years ago."],
                ["Single-family estate; a handwritten note traces it to 1946.", "Deaccessioned from a small county museum."],
                ["Documented in a 1931 saleroom catalog.", "Ex-collection of a noted connoisseur, with letters."]
            ]
            return pools[min(2, max(0, bucket))]
        case .material:
            let mats = bucket == 0 ? info.materialsLow : (bucket == 1 ? info.materialsMid : info.materialsHigh)
            return mats.map { "Material: \($0)." }
        case .oddity:
            let pools: [[String]] = [
                ["Dealers say the market for these has gone quiet.", "A niche piece — the right buyer may take a while to appear."],
                ["Steady interest at recent sales.", "A dependable seller in any honest shop."],
                ["Collectors are hunting these this season.", "Two rival collectors were overheard asking after one just like it."]
            ]
            return pools[min(2, max(0, bucket))]
        }
    }

    // MARK: - Legendary items (2 per category, indices 0...23; category = id / 2)

    struct LegendaryDef {
        let id: Int
        let name: String
        let lore: String
        let era: Int
    }

    static let legendaries: [LegendaryDef] = [
        LegendaryDef(id: 0, name: "The Meridian Regulator",
                     lore: "Said to have kept the railway's master time for forty years without losing a second.", era: 3),
        LegendaryDef(id: 1, name: "Whisperwind Carriage Clock",
                     lore: "Its chime is pitched so low that only the patient ever hear it.", era: 4),
        LegendaryDef(id: 2, name: "The Drowned Kiln Vase",
                     lore: "Recovered from a flooded kiln in 1911; the glaze crazed into a map of rivers.", era: 2),
        LegendaryDef(id: 3, name: "Empress Teacup of Konigsfeld",
                     lore: "The pattern was retired the day the empress abdicated.", era: 4),
        LegendaryDef(id: 4, name: "Harbor at Last Light",
                     lore: "Corvi's final harbor, painted the winter the port froze solid.", era: 3),
        LegendaryDef(id: 5, name: "The Unfinished Bride",
                     lore: "The sitter vanished before the last sitting; her left hand is only sketched.", era: 4),
        LegendaryDef(id: 6, name: "Atlas of Impossible Coasts",
                     lore: "Charts three islands that no ship has ever found.", era: 4),
        LegendaryDef(id: 7, name: "The Aldermoor Herbal",
                     lore: "Bound in vellum and annotated by four generations of one family's physicians.", era: 4),
        LegendaryDef(id: 8, name: "The Somersault King",
                     lore: "The only Maison Lumen acrobat that lands its triple flip.", era: 2),
        LegendaryDef(id: 9, name: "Nightingale No. 9",
                     lore: "A clockwork bird whose song was transcribed by a court composer.", era: 3),
        LegendaryDef(id: 10, name: "The Argentum Wager Cup",
                     lore: "Won and lost at cards eleven documented times.", era: 4),
        LegendaryDef(id: 11, name: "Candelabrum of the Nine Sisters",
                     lore: "Cast for a lighthouse dinner that never took place.", era: 3),
        LegendaryDef(id: 12, name: "The Eclipse Expedition Camera",
                     lore: "Carried up a volcano in 1919 to photograph totality.", era: 2),
        LegendaryDef(id: 13, name: "Luminar Prototype Zero",
                     lore: "The factory ledger lists it as destroyed. The ledger is wrong.", era: 2),
        LegendaryDef(id: 14, name: "The Aurora Cathedral",
                     lore: "Its speaker cloth glows faintly under lamplight; nobody agrees why.", era: 2),
        LegendaryDef(id: 15, name: "Voxhall of the North Station",
                     lore: "Played the armistice announcement to a platform of five hundred souls.", era: 2),
        LegendaryDef(id: 16, name: "The Verlaine Mourning Star",
                     lore: "Seven old-cut diamonds set around a lock of unknown hair.", era: 3),
        LegendaryDef(id: 17, name: "Signet of the Gilt Anchor",
                     lore: "Every impression it leaves shows a different tide mark, or so the story goes.", era: 4),
        LegendaryDef(id: 18, name: "The Marquetry Room Sample",
                     lore: "A salesman's masterpiece: forty-one woods in a chest the size of a loaf.", era: 3),
        LegendaryDef(id: 19, name: "Apprentice Chest of Toller",
                     lore: "The apprentice was refused his mastership; the chest says the guild was wrong.", era: 4),
        LegendaryDef(id: 20, name: "The Regulus Orrery",
                     lore: "Its Saturn carries a ninth moon that astronomers confirmed only decades later.", era: 4),
        LegendaryDef(id: 21, name: "Sextant of the Silent Fleet",
                     lore: "The only instrument recovered from the fleet, still reading true.", era: 3),
        LegendaryDef(id: 22, name: "Dr. Ostrander's Last Cabinet",
                     lore: "Seventeen drawers; the seventeenth is always locked.", era: 3),
        LegendaryDef(id: 23, name: "The Bottled Squall",
                     lore: "A ship in a bottle whose sea, in the right light, appears to move.", era: 2)
    ]

    static func legendaryCategory(_ id: Int) -> LotCategory {
        LotCategory(rawValue: id / 2) ?? .curiosities
    }

    // MARK: - Perks

    struct PerkDef: Identifiable {
        let id: Int
        let name: String
        let blurb: String
        let price: Int
    }

    static let perks: [PerkDef] = [
        PerkDef(id: 0, name: "Jeweler's Loupe", blurb: "Reveals the concealed detail on every lot in the preview.", price: 400),
        PerkDef(id: 1, name: "Auctioneer's Ledger", blurb: "Read the room: shows each rival bidder's mood at the current price.", price: 650),
        PerkDef(id: 2, name: "Porter Service", blurb: "Buyer's premium reduced by 20% at every venue.", price: 900),
        PerkDef(id: 3, name: "Silver Tongue", blurb: "Shop buyers offer about 5% more for your items.", price: 1_200),
        PerkDef(id: 4, name: "Restorer's Kit", blurb: "Won lots are cleaned on arrival: +5 condition, raising resale value.", price: 1_500),
        PerkDef(id: 5, name: "Shelf Space", blurb: "No more daily shelf fees on listed items.", price: 800),
        PerkDef(id: 6, name: "Market Wire", blurb: "Shows each lot's demand outlook in the preview.", price: 1_000),
        PerkDef(id: 7, name: "Sharp Eye Tuition", blurb: "Sharp Eye appraisal bonuses are doubled.", price: 2_000)
    ]

    // MARK: - AI names

    static func namePool(_ p: AIPersona) -> [String] {
        switch p {
        case .curator: return ["Dr. Hale", "Prof. Merriweather", "Ms. Okafor"]
        case .flipper: return ["Sid the Flip", "Marco Bell", "Rennie Voss"]
        case .sentimental: return ["Mrs. Abernathy", "Uncle Pim", "Dora Quince"]
        case .hawk: return ["Len Corby", "Vesper Lane", "The Hawk"]
        case .rival: return ["Aurelia Stone", "V. Blackwood", "Castor Grey"]
        }
    }

    static let buyerNames = [
        "A quiet gentleman in tweed", "The museum's junior buyer", "A honeymooning couple",
        "A set dresser from the theatre", "An interior decorator", "A retired sea captain",
        "A collector who pays in crisp bills", "The bookshop owner next door",
        "A young architect", "A grandmother with exact taste"
    ]

    // MARK: - Achievements

    struct AchievementDef: Identifiable {
        let id: String
        let name: String
        let blurb: String
    }

    static let achievements: [AchievementDef] = [
        AchievementDef(id: "first_hammer", name: "First Hammer", blurb: "Win your first lot at auction."),
        AchievementDef(id: "first_flip", name: "First Flip", blurb: "Sell an item from your shop for a profit."),
        AchievementDef(id: "double_up", name: "Double Up", blurb: "Sell an item for at least twice what you paid."),
        AchievementDef(id: "sniper", name: "Sniper", blurb: "Win a lot for less than half its true value."),
        AchievementDef(id: "sharp_eye", name: "Sharp Eye", blurb: "Appraise a lot within 15% of its true value."),
        AchievementDef(id: "perfect_preview", name: "Perfect Preview", blurb: "Every appraisal in a day lands within 15%."),
        AchievementDef(id: "full_house", name: "Full House", blurb: "Acquire items from all 12 categories."),
        AchievementDef(id: "big_fish", name: "Big Fish", blurb: "Win a lot worth $5,000 or more."),
        AchievementDef(id: "venue_1", name: "Rivertown Ticket", blurb: "Unlock the Rivertown Rooms."),
        AchievementDef(id: "venue_2", name: "City Credentials", blurb: "Unlock the City Salerooms."),
        AchievementDef(id: "venue_3", name: "Heritage Invitation", blurb: "Unlock Heritage House."),
        AchievementDef(id: "venue_4", name: "Metropolitan Key", blurb: "Unlock the Grand Metropolitan."),
        AchievementDef(id: "legend_1", name: "Legendary Find", blurb: "Acquire your first legendary item."),
        AchievementDef(id: "legend_3", name: "Trio of Legends", blurb: "Acquire three legendary items."),
        AchievementDef(id: "legend_12", name: "Half the Codex", blurb: "Acquire twelve legendary items."),
        AchievementDef(id: "legend_24", name: "The Full Codex", blurb: "Acquire all twenty-four legendary items."),
        AchievementDef(id: "streak_3", name: "Regular Bidder", blurb: "Reach a 3-day Daily Auction streak."),
        AchievementDef(id: "streak_7", name: "Fixture of the Rooms", blurb: "Reach a 7-day Daily Auction streak."),
        AchievementDef(id: "rich_10k", name: "Deep Pockets", blurb: "Hold a bankroll of $10,000."),
        AchievementDef(id: "rich_50k", name: "Attic Tycoon", blurb: "Hold a bankroll of $50,000."),
        AchievementDef(id: "hundred_hammers", name: "Hundred Hammers", blurb: "Win 100 lots at auction."),
        AchievementDef(id: "shopkeeper", name: "Shopkeeper", blurb: "Sell 25 items from your shop."),
        AchievementDef(id: "patient_seller", name: "Patient Seller", blurb: "Sell an item after holding it for 5 or more days."),
        AchievementDef(id: "scholar", name: "Scholar of the Trade", blurb: "Purchase all 8 skills.")
    ]
}
