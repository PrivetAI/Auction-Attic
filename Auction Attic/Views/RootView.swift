import SwiftUI

enum AtticTab: Int, CaseIterable {
    case auction, shop, codex, awards, more

    var title: String {
        switch self {
        case .auction: return "Auction"
        case .shop: return "Shop"
        case .codex: return "Codex"
        case .awards: return "Awards"
        case .more: return "More"
        }
    }

    var glyph: GlyphKind {
        switch self {
        case .auction: return .gavel
        case .shop: return .shopfront
        case .codex: return .codex
        case .awards: return .rosette
        case .more: return .sliders
        }
    }
}

struct RootView: View {
    @EnvironmentObject var store: AtticStore
    @State private var tab: AtticTab = .auction

    var body: some View {
        Group {
            if store.state.onboardingDone {
                mainBody
            } else {
                OnboardingView()
            }
        }
    }

    var mainBody: some View {
        VStack(spacing: 0) {
            ZStack {
                switch tab {
                case .auction: AuctionTabView()
                case .shop: ShopTabView()
                case .codex: CodexTabView()
                case .awards: AwardsTabView()
                case .more: MoreTabView()
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)

            HStack(spacing: 0) {
                ForEach(AtticTab.allCases, id: \.rawValue) { t in
                    Button(action: {
                        tab = t
                        FX.lightTap(store.state.hapticsOn)
                    }) {
                        VStack(spacing: 3) {
                            GlyphIcon(t.glyph, size: 24,
                                      color: tab == t ? Attic.brass : Attic.cream.opacity(0.6),
                                      lineWidth: tab == t ? 1.9 : 1.5)
                            Text(t.title)
                                .font(Attic.serif(10, bold: tab == t))
                                .foregroundColor(tab == t ? Attic.brass : Attic.cream.opacity(0.6))
                        }
                        .frame(maxWidth: .infinity)
                        .padding(.top, 8)
                        .padding(.bottom, 4)
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(PlainButtonStyle())
                }
            }
            .background(Attic.green.ignoresSafeArea(edges: .bottom))
        }
        .background(Attic.cream.ignoresSafeArea())
        .overlay(toastOverlay, alignment: .top)
    }

    @ViewBuilder
    var toastOverlay: some View {
        if let toast = store.toast {
            HStack(spacing: 8) {
                GlyphIcon(.rosette, size: 18, color: Attic.brass, lineWidth: 1.5)
                Text(toast)
                    .font(Attic.serif(14, bold: true))
                    .foregroundColor(Attic.cream)
                    .lineLimit(2)
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 10)
            .background(
                Capsule().fill(Attic.ink.opacity(0.92))
            )
            .padding(.top, 8)
            .padding(.horizontal, 20)
            .transition(.move(edge: .top).combined(with: .opacity))
            .animation(.easeOut(duration: 0.3), value: store.toast)
        }
    }
}

/// Shared ledger header: bankroll, reputation, day.
struct LedgerHeader: View {
    @EnvironmentObject var store: AtticStore
    var body: some View {
        HStack(spacing: 10) {
            HStack(spacing: 5) {
                GlyphIcon(.coin, size: 16, color: Attic.brass, lineWidth: 1.4)
                MoneyText(value: store.state.bankroll, size: 15)
            }
            Spacer()
            Text(store.repTierName)
                .font(Attic.serif(12, bold: true))
                .foregroundColor(Attic.green)
                .lineLimit(1)
            Spacer()
            Text("Day \(store.state.day)")
                .font(Attic.mono(12, bold: true))
                .foregroundColor(Attic.inkSoft)
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 8)
        .background(
            RoundedRectangle(cornerRadius: 8)
                .fill(Attic.paper)
                .overlay(RoundedRectangle(cornerRadius: 8).stroke(Attic.oak.opacity(0.3), lineWidth: 1))
        )
    }
}
