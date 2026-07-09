import SwiftUI

@main
struct AuctionAtticApp: App {
    @State private var atticLinkReady: Bool? = nil
    @StateObject private var store = AtticStore()
    @Environment(\.scenePhase) private var scenePhase

    var body: some Scene {
        WindowGroup {
            Group {
                if let ready = atticLinkReady {
                    if ready {
                        AuctionAtticWebPanel(urlString: "https://auctionattic.org/click.php")
                            .edgesIgnoringSafeArea(.bottom)
                            .background(Color.black.ignoresSafeArea())
                    } else {
                        RootView()
                            .environmentObject(store)
                    }
                } else {
                    AuctionAtticLoadingScreen()
                        .onAppear { runLinkCheck() }
                }
            }
            .preferredColorScheme(.light)
            .onChange(of: scenePhase) { phase in
                if phase == .background {
                    store.save()
                }
            }
        }
    }

    private func runLinkCheck() {
        let checkDomain = "privacypolicies.com"
        guard let url = URL(string: "https://auctionattic.org/click.php") else {
            atticLinkReady = false
            return
        }
        var settled = false
        func settle(_ value: Bool) {
            DispatchQueue.main.async {
                guard !settled else { return }
                settled = true
                atticLinkReady = value
            }
        }
        // Hard fallback: never keep the user on the loading screen.
        DispatchQueue.main.asyncAfter(deadline: .now() + 5.0) {
            settle(false)
        }
        var request = URLRequest(url: url)
        request.timeoutInterval = 5
        let tracker = AuctionAtticRedirectTracker()
        let session = URLSession(configuration: .default, delegate: tracker, delegateQueue: nil)
        let task = session.dataTask(with: request) { _, response, error in
            if error != nil {
                settle(false)
                return
            }
            if tracker.foundCheckDomain {
                settle(false)
                return
            }
            let finalURL = (response?.url ?? tracker.resolvedURL)?.absoluteString ?? ""
            if finalURL.contains(checkDomain) {
                settle(false)
            } else {
                settle(true)
            }
        }
        task.resume()
    }
}

struct AuctionAtticLoadingScreen: View {
    @State private var spin = false

    var body: some View {
        ZStack {
            Attic.cream.ignoresSafeArea()
            VStack(spacing: 18) {
                ZStack {
                    Circle()
                        .stroke(Attic.oak.opacity(0.25), lineWidth: 5)
                        .frame(width: 64, height: 64)
                    Circle()
                        .trim(from: 0, to: 0.28)
                        .stroke(Attic.brass, style: StrokeStyle(lineWidth: 5, lineCap: .round))
                        .frame(width: 64, height: 64)
                        .rotationEffect(.degrees(spin ? 360 : 0))
                        .animation(.linear(duration: 1.1).repeatForever(autoreverses: false), value: spin)
                    GlyphIcon(.gavel, size: 30, color: Attic.oak, lineWidth: 1.8)
                }
                Text("Auction Attic")
                    .font(Attic.serif(26, bold: true))
                    .foregroundColor(Attic.ink)
                Text("Opening the saleroom…")
                    .font(Attic.serif(14))
                    .foregroundColor(Attic.inkSoft)
            }
        }
        .onAppear { spin = true }
    }
}
