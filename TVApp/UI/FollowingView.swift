import SwiftUI
import KickUnblockCore

struct FollowingView: View {
    @EnvironmentObject private var model: TVModel
    @State private var channels: [TVChannel] = []
    @State private var loaded = false

    private let liveColumns = Array(repeating: GridItem(.flexible(), spacing: 48), count: 4)
    private let offlineColumns = Array(repeating: GridItem(.flexible(), spacing: 30), count: 6)

    var body: some View {
        ScrollView {
            if model.follows.isEmpty {
                StatusMessage(systemImage: "heart", text: "You haven't followed any channels yet. Open a channel and select Follow.")
            } else {
                VStack(alignment: .leading, spacing: 40) {
                    let live = channels.filter(\.isLive).sorted { ($0.viewers ?? 0) > ($1.viewers ?? 0) }
                    let offline = channels.filter { !$0.isLive }
                    if !live.isEmpty {
                        Text("Currently live").font(.title3.weight(.bold))
                        LazyVGrid(columns: liveColumns, spacing: 40) {
                            ForEach(live) { c in
                                StreamTile(stream: c.asStream) { model.watchLive(c) }
                                    .contextMenu { NavigationLink("Open channel", value: ChannelRoute(slug: c.slug)) }
                            }
                        }
                    }
                    if !offline.isEmpty {
                        Text("Offline").font(.title3.weight(.bold))
                        LazyVGrid(columns: offlineColumns, spacing: 30) {
                            ForEach(offline) { c in
                                NavigationLink(value: ChannelRoute(slug: c.slug)) {
                                    VStack(spacing: 16) {
                                        Avatar(url: c.avatarURL, size: 150)
                                        Text(c.displayName).font(.callout.weight(.semibold)).lineLimit(1)
                                    }
                                    .padding(.vertical, 20)
                                }
                                .buttonStyle(.borderless)
                            }
                        }
                    }
                    if !loaded { ProgressView().frame(maxWidth: .infinity) }
                }
                .padding(.horizontal, 20)
            }
        }
        .navigationTitle("Following")
        .tvRoutes()
        .task(id: model.follows) { await reload() }
        .onAppear { if loaded { Task { await reload() } } }
    }

    private func reload() async {
        channels = await model.followedChannels(keeping: channels)
        loaded = true
    }
}
