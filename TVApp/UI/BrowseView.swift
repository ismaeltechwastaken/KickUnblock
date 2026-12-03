import SwiftUI
import KickUnblockCore

struct BrowseView: View {
    @EnvironmentObject private var model: TVModel
    @State private var categories: [TVCategory] = []
    @State private var page = 1
    @State private var hasMore = true
    @State private var loading = false
    @State private var error: String?

    private let columns = Array(repeating: GridItem(.flexible(), spacing: 40), count: 6)

    var body: some View {
        ScrollView {
            if let error, categories.isEmpty {
                StatusMessage(systemImage: "wifi.exclamationmark", text: error) { Task { await load(reset: true) } }
            } else {
                LazyVGrid(columns: columns, spacing: 40) {
                    ForEach(categories) { c in
                        CategoryTile(category: c)
                            .onAppear { if c.id == categories.last?.id { Task { await load(reset: false) } } }
                    }
                }
                .padding(.horizontal, 20)
            }
        }
        .navigationTitle("Categories")
        .tvRoutes()
        .task { if categories.isEmpty { await load(reset: true) } }
    }

    private func load(reset: Bool) async {
        if reset { page = 1; hasMore = true; error = nil }
        guard hasMore, !loading else { return }
        loading = true
        defer { loading = false }
        do {
            let p = try await model.categories(page: page)
            let seen = reset ? [] : Set(categories.map(\.id))
            categories = (reset ? [] : categories) + p.items.filter { !seen.contains($0.id) }
            hasMore = p.hasMore
            page += 1
        } catch {
            if categories.isEmpty { self.error = error.localizedDescription }
        }
    }
}

struct CategoryView: View {
    @EnvironmentObject private var model: TVModel
    let category: TVCategory
    @State private var streams: [TVStream] = []
    @State private var page = 1
    @State private var hasMore = true
    @State private var loading = false
    @State private var error: String?
    @FocusState private var focused: String?

    private let columns = Array(repeating: GridItem(.flexible(), spacing: 48), count: 4)

    var body: some View {
        ScrollView {
            if let error, streams.isEmpty {
                StatusMessage(systemImage: "wifi.exclamationmark", text: error) { Task { await load() } }
            } else if streams.isEmpty && !hasMore {
                StatusMessage(systemImage: "moon.zzz", text: "No livestreams found for \(category.name)")
            } else {
                LazyVGrid(columns: columns, spacing: 40) {
                    ForEach(streams) { s in
                        StreamTile(stream: s) { Task { await model.watchLive(slug: s.slug) } }
                            .focused($focused, equals: s.id)
                            .contextMenu { NavigationLink("Open channel", value: ChannelRoute(slug: s.slug)) }
                            .onAppear { if s.id == streams.last?.id { Task { await load() } } }
                    }
                }
                .padding(.horizontal, 20)
            }
        }
        .navigationTitle(category.name)
        .task { if streams.isEmpty { await load() } }
    }

    private func load() async {
        guard hasMore, !loading else { return }
        loading = true
        defer { loading = false }
        do {
            let p = try await model.streams(in: category, page: page)
            let seen = Set(streams.map(\.id))
            let first = streams.isEmpty
            streams += p.items.filter { !seen.contains($0.id) }
            if first { focused = streams.first?.id }
            hasMore = p.hasMore
            page += 1
            error = nil
        } catch {
            hasMore = false
            if streams.isEmpty { self.error = error.localizedDescription }
        }
    }
}
