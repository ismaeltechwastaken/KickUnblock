import SwiftUI
import KickUnblockCore

struct TVRootView: View {
    @EnvironmentObject private var model: TVModel

    var body: some View {
        TabView {
            NavigationStack { HomeView() }
                .tabItem { Label("Home", systemImage: "house") }
            NavigationStack { FollowingView() }
                .tabItem { Label("Following", systemImage: "heart") }
            NavigationStack { BrowseView() }
                .tabItem { Label("Browse", systemImage: "square.grid.2x2") }
            NavigationStack { SearchView() }
                .tabItem { Label("Search", systemImage: "magnifyingglass") }
            NavigationStack { SettingsView(account: model.account) }
                .tabItem { Label("Settings", systemImage: "gearshape") }
        }
        .tint(.kuAccent)
        .background(Color.kuBackground.ignoresSafeArea())
        .fullScreenCover(item: $model.playing) { request in
            TVPlayerScreen(request: request)
                .environmentObject(model)
        }
        .alert("Can't play", isPresented: Binding(get: { model.playError != nil }, set: { if !$0 { model.playError = nil } })) {
            Button("OK", role: .cancel) {}
        } message: {
            Text(model.playError ?? "")
        }
    }
}

struct ChannelRoute: Hashable {
    let slug: String
}

struct CategoryRoute: Hashable {
    let category: TVCategory
}

extension View {
    func tvRoutes() -> some View {
        navigationDestination(for: ChannelRoute.self) { ChannelView(slug: $0.slug) }
            .navigationDestination(for: CategoryRoute.self) { CategoryView(category: $0.category) }
    }
}
