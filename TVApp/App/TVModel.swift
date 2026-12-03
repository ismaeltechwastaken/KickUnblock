import SwiftUI
import KickUnblockCore

struct PlayRequest: Identifiable, Hashable {
    enum Kind: Hashable { case live, vod }
    let id = UUID()
    let kind: Kind
    let url: URL
    let title: String
    let subtitle: String
    let artworkURL: URL?
    let chat: ChatTarget?
    var slug: String? = nil
    var livestreamID: Int? = nil
}

@MainActor
final class TVModel: ObservableObject {
    let web = KickWebClient()
    let account = TVAccount()
    private let followStore = FollowStore()
    @Published private(set) var follows: [FollowedChannel] = []
    @Published private(set) var globalEmotes: EmoteIndex = .empty
    @Published var playing: PlayRequest?
    @Published var playError: String?

    @Published private(set) var importStatus: String?
    private var vodRequest: UUID?

    init() { follows = followStore.all() }

    func makePresence() -> KickViewerPresence {
        let account = account
        return KickViewerPresence { await account.headers }
    }

    var hidesMature: Bool { UserDefaults.standard.bool(PrefKey.hideMature, default: TweakDefault.hideMature) }

    func isFollowing(_ slug: String) -> Bool { follows.contains { $0.slug == slug.lowercased() } }

    func toggleFollow(_ c: TVChannel) {
        if isFollowing(c.slug) {
            followStore.unfollow(c.slug)
        } else {
            followStore.follow(FollowedChannel(slug: c.slug.lowercased(), broadcasterUserID: c.broadcasterUserID,
                                               displayName: c.displayName, avatarURL: c.avatarURL?.absoluteString))
        }
        follows = followStore.all()
    }

    func importFollows() async {
        guard importStatus != "Importing…", let me = account.identity else { return }
        importStatus = "Importing…"
        do {
            let channels = try await account.followedChannels()
            guard account.identity == me else { importStatus = nil; return }
            var added = 0
            for c in channels where !followStore.isFollowing(c.slug) { followStore.follow(c); added += 1 }
            follows = followStore.all()
            importStatus = added == 0 ? "No new channels to import." : "Imported \(added) channel\(added == 1 ? "" : "s")."
        } catch {
            importStatus = account.identity == me ? error.localizedDescription : nil
        }
    }

    func resetImportStatus() { importStatus = nil }

    func clearFollows() {
        followStore.removeAll()
        follows = []
    }

    func reloadGlobalEmotes() async {
        guard UserDefaults.standard.bool(PrefKey.emotes7TV, default: TweakDefault.emotes7TV) else { globalEmotes = .empty; return }
        if let index = await SevenTV.fetchGlobal() { globalEmotes = index }
    }

    // MARK: playback

    func watchLive(slug: String) async {
        do {
            play(try await channel(slug))
        } catch {
            playError = error.localizedDescription
        }
    }

    func watchLive(_ c: TVChannel) {
        Task { await watchLive(slug: c.slug) }
    }

    private func play(_ c: TVChannel) {
        guard c.isLive, let url = c.hlsURL else { playError = "\(c.displayName) is offline."; return }
        playing = PlayRequest(kind: .live, url: url, title: c.title ?? c.displayName,
                              subtitle: [c.displayName, c.category].compactMap { $0 }.joined(separator: " · "),
                              artworkURL: c.avatarURL, chat: c.chatTarget, slug: c.slug, livestreamID: c.livestreamID)
    }

    func watch(_ v: VODItem, channel c: TVChannel) async {
        let request = UUID()
        vodRequest = request
        defer { if vodRequest == request { vodRequest = nil } }
        var id = c.channelID
        if id == nil { id = try? await web.channel(c.slug).id }
        var url: URL?
        if let id { url = try? await web.recordingURL(for: v, channelID: id) }
        guard vodRequest == request, playing == nil else { return }
        guard let url else {
            playError = "This video is currently unavailable."
            return
        }
        playing = PlayRequest(kind: .vod, url: url, title: v.title, subtitle: c.displayName, artworkURL: v.thumbnailURL, chat: nil)
    }
}
