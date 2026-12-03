import SwiftUI
import KickUnblockCore

struct ChannelView: View {
    @EnvironmentObject private var model: TVModel
    let slug: String
    @State private var channel: TVChannel?
    @State private var videos: [VODItem] = []
    @State private var error: String?
    @FocusState private var action: String?

    var body: some View {
        ScrollView {
            if let channel {
                VStack(alignment: .leading, spacing: 40) {
                    header(channel)
                    if !videos.isEmpty {
                        Text("Recent broadcasts").font(.title3.weight(.bold))
                        ScrollView(.horizontal) {
                            LazyHStack(spacing: 48) {
                                ForEach(videos) { v in
                                    VideoTile(video: v) { Task { await model.watch(v, channel: channel) } }.frame(width: 480)
                                }
                            }
                            .padding(.vertical, 30)
                        }
                        .scrollClipDisabled()
                    } else if !channel.isLive {
                        Text("Sorry there is nothing to show for this channel.").foregroundStyle(.kuSecondary)
                    }
                }
                .padding(.horizontal, 20)
            } else if let error {
                StatusMessage(systemImage: "exclamationmark.triangle", text: error) { Task { await load() } }
            } else {
                ProgressView().frame(maxWidth: .infinity).padding(120)
            }
        }
        .background(alignment: .top) {
            if let url = channel?.bannerURL ?? channel?.previewURL {
                RemoteImage(url: url).frame(height: 620).clipped().opacity(0.35)
                    .mask(LinearGradient(colors: [.black, .clear], startPoint: .top, endPoint: .bottom))
                    .ignoresSafeArea()
            }
        }
        .task(id: model.playing?.id) {
            guard model.playing == nil else { return }
            guard channel != nil else { return await load() }
            guard let c = try? await model.channel(slug), !Task.isCancelled else { return }
            channel = c
            if !c.isLive, action == "watch" { action = "follow" }
        }
    }

    private func header(_ c: TVChannel) -> some View {
        HStack(alignment: .center, spacing: 40) {
            Avatar(url: c.avatarURL, size: 200)
                .overlay(Circle().strokeBorder(c.isLive ? Color.kuAccent : .clear, lineWidth: 6))
            VStack(alignment: .leading, spacing: 14) {
                HStack(spacing: 14) {
                    Text(c.displayName).font(.title.weight(.bold))
                    if c.verified { Image(systemName: "checkmark.seal.fill").foregroundStyle(.kuAccent) }
                }
                if let f = c.followers { Text("\(DisplayFormat.compactCount(f)) followers").foregroundStyle(.kuSecondary) }
                if c.isLive {
                    Text(c.title ?? "").font(.headline).lineLimit(2)
                    HStack(spacing: 16) {
                        LiveBadge(viewers: c.viewers)
                        if let cat = c.category { Text(cat).font(.caption).foregroundStyle(.kuSecondary) }
                    }
                } else {
                    Text("OFFLINE").font(.caption2.weight(.heavy)).foregroundStyle(.kuSecondary)
                        .padding(.horizontal, 10).padding(.vertical, 4)
                        .background(.white.opacity(0.12), in: RoundedRectangle(cornerRadius: 6))
                }
                HStack(spacing: 30) {
                    if c.isLive {
                        Button { model.watchLive(c) } label: { Label("Watch live", systemImage: "play.fill") }
                            .focused($action, equals: "watch")
                    }
                    Button { model.toggleFollow(c) } label: {
                        Label(model.isFollowing(c.slug) ? "Unfollow" : "Follow",
                              systemImage: model.isFollowing(c.slug) ? "heart.fill" : "heart")
                    }
                    .focused($action, equals: "follow")
                }
                .padding(.top, 10)
            }
            Spacer(minLength: 0)
        }
        .padding(.top, 40)
    }

    private func load() async {
        error = nil
        do {
            async let v = try? model.videos(slug)
            channel = try await model.channel(slug)
            videos = await v ?? []
            action = channel?.isLive == true ? "watch" : "follow"
        } catch {
            self.error = error.localizedDescription
        }
    }
}
