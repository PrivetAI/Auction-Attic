import SwiftUI

struct CodexTabView: View {
    @EnvironmentObject var store: AtticStore

    var body: some View {
        NavigationView {
            ScrollView {
                VStack(spacing: 14) {
                    Text("Collection Codex")
                        .font(Attic.serif(26, bold: true))
                        .foregroundColor(Attic.ink)
                        .padding(.top, 8)
                    Text("Every trade you master, every legend you land.")
                        .font(Attic.serif(13))
                        .foregroundColor(Attic.inkSoft)

                    SectionTitle("Categories (\(store.state.categoriesAcquired.count)/12)")
                    LazyVGrid(columns: [GridItem(.adaptive(minimum: 100), spacing: 10)], spacing: 10) {
                        ForEach(LotCategory.allCases) { cat in
                            categoryTile(cat)
                        }
                    }

                    SectionTitle("Legendary Items (\(store.state.legendariesFound.count)/24)")
                    VStack(spacing: 8) {
                        ForEach(ContentLibrary.legendaries, id: \.id) { def in
                            legendaryRow(def)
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
    }

    func categoryTile(_ cat: LotCategory) -> some View {
        let owned = store.state.categoriesAcquired.contains(cat.rawValue)
        return VStack(spacing: 6) {
            GlyphIcon(.category(cat), size: 34,
                      color: owned ? Attic.oak : Attic.oak.opacity(0.3),
                      lineWidth: 1.6)
            Text(ContentLibrary.info(cat).name)
                .font(Attic.serif(10, bold: owned))
                .foregroundColor(owned ? Attic.ink : Attic.inkSoft)
                .multilineTextAlignment(.center)
                .lineLimit(2)
                .minimumScaleFactor(0.7)
            Text(owned ? "Collected" : "Not yet won")
                .font(Attic.serif(9))
                .foregroundColor(owned ? Attic.green : Attic.inkSoft.opacity(0.7))
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 10)
        .padding(.horizontal, 4)
        .background(
            RoundedRectangle(cornerRadius: 10)
                .fill(Attic.paper)
                .overlay(RoundedRectangle(cornerRadius: 10)
                    .stroke(owned ? Attic.green.opacity(0.5) : Attic.oak.opacity(0.25), lineWidth: 1))
        )
    }

    func legendaryRow(_ def: ContentLibrary.LegendaryDef) -> some View {
        let found = store.state.legendariesFound.contains(def.id)
        let cat = ContentLibrary.legendaryCategory(def.id)
        return HStack(alignment: .top, spacing: 12) {
            ZStack {
                RoundedRectangle(cornerRadius: 8)
                    .fill(Attic.cream)
                RoundedRectangle(cornerRadius: 8)
                    .stroke(found ? Attic.brass : Attic.oak.opacity(0.3), lineWidth: found ? 2 : 1)
                if found {
                    GlyphIcon(.category(cat), size: 26, color: Attic.brass, lineWidth: 1.6)
                } else {
                    GlyphIcon(.lock, size: 20, color: Attic.oak.opacity(0.5), lineWidth: 1.5)
                }
            }
            .frame(width: 44, height: 44)
            VStack(alignment: .leading, spacing: 3) {
                Text(found ? def.name : "? ? ?")
                    .font(Attic.serif(15, bold: true))
                    .foregroundColor(found ? Attic.ink : Attic.inkSoft)
                Text(ContentLibrary.info(cat).name)
                    .font(Attic.serif(11))
                    .foregroundColor(Attic.inkSoft)
                Text(found ? def.lore : "Its story is still out there, in some auction room or attic.")
                    .font(Attic.serif(12))
                    .italic()
                    .foregroundColor(found ? Attic.green : Attic.inkSoft.opacity(0.7))
                    .fixedSize(horizontal: false, vertical: true)
            }
            Spacer(minLength: 0)
        }
        .atticCard(padding: 10)
    }
}

// MARK: - Awards tab

struct AwardsTabView: View {
    @EnvironmentObject var store: AtticStore

    var body: some View {
        NavigationView {
            ScrollView {
                VStack(spacing: 14) {
                    Text("Awards")
                        .font(Attic.serif(26, bold: true))
                        .foregroundColor(Attic.ink)
                        .padding(.top, 8)
                    Text("\(store.state.achievementsUnlocked.count) of \(ContentLibrary.achievements.count) earned")
                        .font(Attic.mono(13, bold: true))
                        .foregroundColor(Attic.green)

                    VStack(spacing: 8) {
                        ForEach(ContentLibrary.achievements) { def in
                            achievementRow(def)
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
    }

    func achievementRow(_ def: ContentLibrary.AchievementDef) -> some View {
        let unlocked = store.state.achievementsUnlocked.contains(def.id)
        return HStack(spacing: 12) {
            ZStack {
                Circle()
                    .fill(unlocked ? Attic.brass.opacity(0.18) : Attic.paper)
                Circle()
                    .stroke(unlocked ? Attic.brass : Attic.oak.opacity(0.3), lineWidth: unlocked ? 2 : 1)
                GlyphIcon(.rosette, size: 22,
                          color: unlocked ? Attic.brass : Attic.oak.opacity(0.35), lineWidth: 1.5)
            }
            .frame(width: 42, height: 42)
            VStack(alignment: .leading, spacing: 2) {
                Text(def.name)
                    .font(Attic.serif(15, bold: true))
                    .foregroundColor(unlocked ? Attic.ink : Attic.inkSoft)
                Text(def.blurb)
                    .font(Attic.serif(12))
                    .foregroundColor(Attic.inkSoft)
                    .fixedSize(horizontal: false, vertical: true)
            }
            Spacer()
            if unlocked {
                GlyphIcon(.check, size: 18, color: Attic.green, lineWidth: 2)
            }
        }
        .atticCard(padding: 10)
        .opacity(unlocked ? 1 : 0.8)
    }
}
