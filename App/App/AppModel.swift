import SwiftUI
import KickUnblockCore

@MainActor
final class AppModel: ObservableObject {
    let auth = AuthManager()
    let webSession = KickWebSession()
    let follows = FollowStore()
    let savedStore = SavedClipStore()
    let web = KickWebClient()
    let router = ProviderRouter()
    let playback = PlaybackSession()

    @Published var followed: [FollowedChannel] = []
    @Published var saved: [SavedClip] = []
    @Published var globalEmotes: EmoteIndex = .empty
    @Published var fallbackNotice: String?
    @Published var showTweaks = false
    @Published var pendingChannel: String?
    @Published var channelRequest: ChannelRequest?
    var visibleChannel: String?

    lazy var api = KickAPIClient(token: { [auth] in try await auth.validAccessToken() })

    func bootstrap() async {
        playback.presence = KickViewerPresence { [webSession] in await webSession.presenceHeaders() }
        followed = follows.all()
        saved = savedStore.all()
        if let tpl = UserDefaults.standard.string(forKey: PrefKey.kickEmoteURLTemplate), !tpl.isEmpty {
            KickEmoteCDN.urlTemplate = tpl
        }
        await reloadGlobalEmotes()
    }

    // MARK: follows & saved

    func isFollowing(_ slug: String) -> Bool { followed.contains { $0.slug == slug.lowercased() } }

    func toggleFollow(slug: String, id: Int?, name: String, avatar: String?) {
        if follows.isFollowing(slug) { follows.unfollow(slug) }
        else { follows.follow(FollowedChannel(slug: slug, broadcasterUserID: id, displayName: name, avatarURL: avatar)) }
        followed = follows.all()
    }

    func isSaved(_ id: String) -> Bool { saved.contains { $0.id == id } }
    func toggleSaved(_ item: SavedClip) { savedStore.toggle(item); saved = savedStore.all() }
    func removeSaved(_ id: String) { savedStore.remove(id); saved = savedStore.all() }

    func clearAllLocalData() {
        playback.close()
        PrefKey.clearAll()
        auth.signOut()
        auth.clearCredentials()
        Task { await webSession.signOut() }
        router.reset()
        URLCache.shared.removeAllCachedResponses()
        ImageLoader.shared.removeAll()
        Task { await DropsThumbnailLoader.shared.removeAll() }
        EmoteDataCache.shared.removeAll()
        followed = []; saved = []
    }

    // MARK: emotes

    private var emoteSetTasks: [String: Task<KickEmoteSets, Error>] = [:]

    func emoteSets(slug: String) async throws -> KickEmoteSets {
        let uid = webSession.identity?.id
        let key = "\(slug.lowercased())#\(uid ?? 0)"
        let task = emoteSetTasks[key] ?? Task { [web, webSession] in
            if uid != nil {
                let subscriber = (try? await webSession.viewerStatus(slug: slug))?.isSubscriber ?? false
                if let sets = try? await webSession.emoteSets(slug: slug, isSubscriber: subscriber), webSession.identity?.id == uid {
                    return sets
                }
            }
            return try await web.emoteSets(slug: slug)
        }
        emoteSetTasks[key] = task
        defer { emoteSetTasks[key] = nil }
        return try await task.value
    }

    func prefetchEmotes(slug: String, recents: [PickerEmote]) async {
        guard let sets = try? await emoteSets(slug: slug) else { return }
        let warm = (recents.isEmpty ? sets.global : recents).prefix(48)
        await withTaskGroup(of: Void.self) { group in
            for e in warm {
                guard let url = e.displayURL else { continue }
                group.addTask { _ = await EmoteDataCache.shared.still(for: url, key: EmoteCacheKey.make(url: url, provider: e.provider)) }
            }
        }
    }

    func reloadGlobalEmotes() async {
        let d = UserDefaults.standard
        var idx = EmoteIndex.empty
        if d.bool(PrefKey.emotes7TV, default: TweakDefault.emotes7TV) {
            idx = idx.merging(await SevenTV.fetchGlobal() ?? .empty)
        }
        if d.bool(PrefKey.emotesBTTVFFZ, default: TweakDefault.emotesBTTVFFZ) {
            idx = idx.merging(await Self.fetch(BTTV.globalURL) { BTTV.index(try JSONDecoder().decode([BTTV.Emote].self, from: $0)) })
            idx = idx.merging(await Self.fetch(FFZ.globalURL) { FFZ.index(try JSONDecoder().decode(FFZ.Global.self, from: $0)) })
        }
        globalEmotes = idx
    }

    private static func fetch(_ url: URL, _ parse: (Data) throws -> EmoteIndex) async -> EmoteIndex {
        guard let (data, resp) = try? await URLSession.shared.data(from: url),
              (resp as? HTTPURLResponse)?.statusCode == 200 else { return .empty }
        return (try? parse(data)) ?? .empty
    }
}
