import SwiftUI

struct RootView: View {
    var body: some View {
        TabView {
            NavigationStack { HistoryView() }
                .tabItem { Label("Log", systemImage: "list.bullet") }

            NavigationStack { StatsView() }
                .tabItem { Label("Stats", systemImage: "chart.line.uptrend.xyaxis") }
        }
    }
}
