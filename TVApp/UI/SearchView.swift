import SwiftUI
import KickUnblockCore

struct SearchView: View {
    @EnvironmentObject private var model: TVModel
    @State private var query = ""
    @State private var results: [TVSearchChannel] = []
    @State private var error: String?
    @State private var searched: String?

    private let columns = Array(repeating: GridItem(.flexible(), spacing: 30), count: 6)

    var body: some View {
        ScrollView {
            if let error {
                StatusMessage(systemImage: "exclamationmark.triangle", text: error)
            } else if results.isEmpty, searched == query, ChannelSearch.query(query) != nil {
                StatusMessage(systemImage: "magnifyingglass", text: "No results found")
            } else {
                LazyVGrid(columns: columns, spacing: 30) {
                    ForEach(results) { r in
                        NavigationLink(value: ChannelRoute(slug: r.slug)) {
                            VStack(spacing: 16) {
                                Avatar(url: r.avatarURL, size: 150)
                                    .overlay(Circle().strokeBorder(r.isLive ? Color.kuAccent : .clear, lineWidth: 5))
                                Text(r.displayName).font(.callout.weight(.semibold)).lineLimit(1)
                                Text(r.isLive ? "Live" : r.followers.map { "\(DisplayFormat.compactCount($0)) followers" } ?? "Offline")
                                    .font(.caption).foregroundStyle(r.isLive ? .kuAccent : .kuSecondary)
                            }
                            .padding(.vertical, 20)
                        }
                        .buttonStyle(.borderless)
                    }
                }
                .padding(.horizontal, 20)
            }
        }
        .searchable(text: $query, prompt: "Search channels")
        .tvRoutes()
        .task(id: query) {
            guard ChannelSearch.query(query) != nil else { results = []; error = nil; return }
            try? await Task.sleep(nanoseconds: 350_000_000)
            guard !Task.isCancelled else { return }
            do {
                results = try await model.search(query)
                searched = query
                error = nil
            } catch where !ChannelSearch.isQuiet(error) {
                self.error = error.localizedDescription
            } catch {}
        }
    }
}
