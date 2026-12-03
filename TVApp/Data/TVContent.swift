import Foundation
import KickUnblockCore

struct TVStream: Identifiable, Hashable, Sendable {
    let id: String
    let slug: String
    let channelName: String
    let title: String
    let viewers: Int?
    let thumbnailURL: URL?
    let avatarURL: URL?
    let category: String?
    let isMature: Bool
}

struct TVCategory: Identifiable, Hashable, Sendable {
    let id: Int
    let name: String
    let slug: String
    let viewers: Int?
    let imageURL: URL?
}

struct TVChannel: Identifiable, Hashable, Sendable {
    var id: String { slug }
    let slug: String
    let displayName: String
    let channelID: Int?
    let chatroomID: Int?
    let broadcasterUserID: Int?
    let avatarURL: URL?
    let bannerURL: URL?
    let previewURL: URL?
    let title: String?
    let isLive: Bool
    let isMature: Bool
    let viewers: Int?
    let category: String?
    let hlsURL: URL?
    let followers: Int?
    let verified: Bool
    var livestreamID: Int? = nil

    var chatTarget: ChatTarget {
        ChatTarget(channelID: channelID, chatroomID: chatroomID, broadcasterUserID: broadcasterUserID, slug: slug)
    }

    var asStream: TVStream {
        TVStream(id: "c\(slug)", slug: slug, channelName: displayName, title: title ?? "", viewers: viewers,
                 thumbnailURL: previewURL, avatarURL: avatarURL, category: category, isMature: isMature)
    }
}

struct TVSearchChannel: Identifiable, Hashable, Sendable {
    let id: Int
    let slug: String
    let displayName: String
    let avatarURL: URL?
    let isLive: Bool
    let followers: Int?
}

extension TVModel {
    // MARK: browse

    func topStreams(cursor: String?) async throws -> (items: [TVStream], next: String?) {
        let l = try await web.livestreams(categoryID: nil, cursor: cursor)
        return (filtered(l.data.livestreams.map(Self.stream)), l.data.pagination?.next_cursor)
    }

    func categories(page: Int) async throws -> (items: [TVCategory], hasMore: Bool) {
        let p = try await web.categories(page: page)
        let items = p.data.filter { !(hidesMature && $0.is_mature == true) }.map {
            TVCategory(id: $0.id, name: $0.name, slug: $0.slug, viewers: $0.viewers, imageURL: $0.imageCandidates.first)
        }
        return (items, p.hasMore)
    }

    func streams(in category: TVCategory, page: Int) async throws -> (items: [TVStream], hasMore: Bool) {
        let p = try await web.livestreams(subcategory: category.slug, page: page)
        let items = p.items(inSubcategory: category.id > 0 ? category.id : nil, slug: category.slug) ?? []
        return (filtered(items.map(Self.stream)), p.hasMore && !items.isEmpty)
    }

    func search(_ term: String) async throws -> [TVSearchChannel] {
        guard let q = ChannelSearch.query(term) else { return [] }
        let found = (try await web.search(q).channels ?? []).map {
            TVSearchChannel(id: $0.id, slug: $0.slug, displayName: $0.displayName,
                            avatarURL: ImageURLSanitizer.url(from: $0.user?.profilePic),
                            isLive: $0.isLive == true, followers: $0.followersCount?.value)
        }
        let key = q.lowercased()
        let exact = found.filter { $0.slug.lowercased() == key || $0.displayName.lowercased() == key }
        return exact + found.filter { !exact.contains($0) }
    }

    // MARK: channel

    func channel(_ slug: String) async throws -> TVChannel {
        async let liveRequest = try? web.channelLivestream(slug)
        let c = try await web.channel(slug)
        let ls = c.livestream
        let fetched = await liveRequest
        let live = c.isLive ? fetched ?? nil : nil
        let banner = c.offline_banner_image?.imageCandidates.first ?? c.banner_image?.imageCandidates.first
        return TVChannel(slug: c.slug, displayName: c.displayName, channelID: c.id, chatroomID: c.chatroom?.id,
                         broadcasterUserID: c.broadcasterUserID, avatarURL: c.artworkURL, bannerURL: banner,
                         previewURL: live?.thumbnail?.imageCandidates.first ?? (c.isLive ? Self.liveThumbnail(c.id) : c.previewImageCandidates.first),
                         title: ls?.session_title ?? live?.session_title, isLive: c.isLive, isMature: ls?.is_mature ?? false,
                         viewers: ls?.viewer_count ?? live?.viewers, category: ls?.categories?.first?.name,
                         hlsURL: c.hlsURL, followers: c.followers_count?.value, verified: c.verified?.value ?? false, livestreamID: ls?.id)
    }

    func videos(_ slug: String) async throws -> [VODItem] { try await web.vods(slug) }

    func followedChannels(keeping previous: [TVChannel] = []) async -> [TVChannel] {
        let saved = follows
        let known = Dictionary(previous.map { ($0.slug, $0) }, uniquingKeysWith: { a, _ in a })
        let slugs = saved.map(\.slug)
        var out: [String: TVChannel] = [:]
        await withTaskGroup(of: (String, TVChannel?).self) { group in
            var it = slugs.makeIterator()
            for _ in 0..<min(6, slugs.count) {
                if let s = it.next() { group.addTask { [web] in (s, try? await Self.channel(s, web: web)) } }
            }
            while let (slug, c) = await group.next() {
                if let c { out[slug] = c }
                if let s = it.next() { group.addTask { [web] in (s, try? await Self.channel(s, web: web)) } }
            }
        }
        return saved.map { f in
            out[f.slug] ?? known[f.slug] ?? TVChannel(slug: f.slug, displayName: f.displayName, channelID: nil, chatroomID: nil,
                                     broadcasterUserID: f.broadcasterUserID, avatarURL: f.avatarURL.flatMap(URL.init(string:)),
                                     bannerURL: nil, previewURL: nil, title: nil, isLive: false, isMature: false, viewers: nil,
                                     category: nil, hlsURL: nil, followers: nil, verified: false)
        }
    }

    nonisolated private static func channel(_ slug: String, web: KickWebClient) async throws -> TVChannel {
        let c = try await web.channel(slug)
        let ls = c.livestream
        return TVChannel(slug: c.slug, displayName: c.displayName, channelID: c.id, chatroomID: c.chatroom?.id,
                         broadcasterUserID: c.broadcasterUserID, avatarURL: c.artworkURL,
                         bannerURL: c.offline_banner_image?.imageCandidates.first ?? c.banner_image?.imageCandidates.first,
                         previewURL: c.isLive ? liveThumbnail(c.id) : c.previewImageCandidates.first, title: ls?.session_title, isLive: c.isLive,
                         isMature: ls?.is_mature ?? false, viewers: ls?.viewer_count, category: ls?.categories?.first?.name,
                         hlsURL: c.hlsURL, followers: c.followers_count?.value, verified: c.verified?.value ?? false, livestreamID: ls?.id)
    }

    nonisolated static func liveThumbnail(_ channelID: Int) -> URL? {
        URL(string: "https://web.kick.com/api/v1/channels/\(channelID)/thumbnail.jpeg?height=720")
    }

    // MARK: mapping

    private func filtered(_ items: [TVStream]) -> [TVStream] {
        hidesMature ? items.filter { !$0.isMature } : items
    }

    static func stream(_ l: WebLivestreamCard) -> TVStream {
        TVStream(id: l.id.value, slug: l.channel.slug, channelName: l.channel.username ?? l.channel.slug,
                 title: l.title ?? "", viewers: l.viewer_count, thumbnailURL: l.thumbnailURL,
                 avatarURL: l.channel.profile_pic.flatMap(URL.init(string:)), category: l.category?.name,
                 isMature: l.is_mature ?? false)
    }

    static func stream(_ l: WebStreamPage.Item) -> TVStream {
        let slug = l.channel?.slug ?? ""
        return TVStream(id: "\(l.id)", slug: slug, channelName: l.channel?.user?.username ?? slug,
                        title: l.session_title ?? "", viewers: l.viewer_count, thumbnailURL: l.thumbnailURL,
                        avatarURL: l.channel?.user?.profilepic.flatMap(URL.init(string:)),
                        category: l.categories?.first?.name, isMature: l.is_mature ?? false)
    }
}
