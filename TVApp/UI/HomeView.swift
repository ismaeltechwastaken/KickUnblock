import SwiftUI
import KickUnblockCore

struct HomeView: View {
    @EnvironmentObject private var model: TVModel
    @State private var streams: [TVStream] = []
    @State private var next: String?
    @State private var liveFollows: [TVChannel] = []
    @State private var categories: [TVCategory] = []
    @State private var error: String?
    @State private var loading = false

    private let columns = Array(repeating: GridItem(.flexible(), spacing: 48), count: 4)

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 48) {
                KickUnblockWordmark(height: 44).padding(.top, 10)
                if !liveFollows.isEmpty {
                    section("Live channels you follow") {
                        ScrollView(.horizontal) {
                            LazyHStack(spacing: 48) {
                                ForEach(liveFollows) { c in
                                    StreamTile(stream: c.asStream) { model.watchLive(c) }.frame(width: 520)
                                }
                            }
                            .padding(.vertical, 30)
                        }
                        .scrollClipDisabled()
                    }
                }
                if !categories.isEmpty {
                    section("Top live categories") {
                        ScrollView(.horizontal) {
                            LazyHStack(spacing: 40) {
                                ForEach(categories) { c in
                                    CategoryTile(category: c).frame(width: 220)
                                }
                            }
                            .padding(.vertical, 30)
                        }
                        .scrollClipDisabled()
                    }
                }
                section("Top live") {
                    if let error, streams.isEmpty {
                        StatusMessage(systemImage: "wifi.exclamationmark", text: error) { Task { await reload() } }
                    } else {
                        LazyVGrid(columns: columns, spacing: 40) {
                            ForEach(streams) { s in
                                StreamTile(stream: s) { Task { await model.watchLive(slug: s.slug) } }
                                    .contextMenu { NavigationLink("Open channel", value: ChannelRoute(slug: s.slug)) }
                                    .onAppear { if s.id == streams.last?.id { Task { await loadMore() } } }
                            }
                        }
                    }
                }
            }
            .padding(.horizontal, 20)
        }
        .tvRoutes()
        .task { if streams.isEmpty { await reload() } }
        .onAppear { if !streams.isEmpty { Task { liveFollows = await model.followedChannels(keeping: liveFollows).filter(\.isLive) } } }
        .onChange(of: model.follows) { Task { liveFollows = await model.followedChannels().filter(\.isLive) } }
    }

    private func section<Content: View>(_ title: String, @ViewBuilder content: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(title).font(.title3.weight(.bold))
            content()
        }
    }

    private func reload() async {
        error = nil
        async let follows = model.followedChannels()
        async let cats = try? model.categories(page: 1)
        do {
            let page = try await model.topStreams(cursor: nil)
            streams = page.items
            next = page.next
        } catch {
            self.error = error.localizedDescription
        }
        categories = Array((await cats)?.items.prefix(20) ?? [])
        liveFollows = await follows.filter(\.isLive)
    }

    private func loadMore() async {
        guard let cursor = next, !loading else { return }
        loading = true
        defer { loading = false }
        guard let page = try? await model.topStreams(cursor: cursor) else { return }
        let seen = Set(streams.map(\.id))
        streams += page.items.filter { !seen.contains($0.id) }
        next = page.next
    }
}
