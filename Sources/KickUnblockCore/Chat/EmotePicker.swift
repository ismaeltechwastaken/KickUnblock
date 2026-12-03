import Foundation

public struct PickerEmote: Codable, Hashable, Sendable, Identifiable {
    public let name: String
    public let kickID: Int?
    public let provider: EmoteProvider
    public let imageURL: URL?
    public let locked: Bool

    public init(name: String, kickID: Int? = nil, provider: EmoteProvider, imageURL: URL? = nil, locked: Bool = false) {
        self.name = name; self.kickID = kickID; self.provider = provider; self.imageURL = imageURL; self.locked = locked
    }

    public var id: String { "\(provider.rawValue):\(kickID.map(String.init) ?? name)" }

    public var chatText: String {
        if provider == .kick, let kickID { return "[emote:\(kickID):\(name)]" }
        return name
    }

    public var displayURL: URL? {
        if provider == .kick, let kickID { return KickEmoteCDN.url(id: String(kickID)) }
        return imageURL
    }

    public static func insert(_ e: PickerEmote, into draft: String) -> String {
        guard !draft.isEmpty else { return e.name + " " }
        let sep = draft.hasSuffix(" ") ? "" : " "
        return draft + sep + e.name + " "
    }

    public static func expand(_ text: String, picked: [PickerEmote]) -> String {
        let tokens = Dictionary(picked.filter { $0.chatText != $0.name }.map { ($0.name, $0.chatText) }, uniquingKeysWith: { a, _ in a })
        guard !tokens.isEmpty else { return text }
        return text.split(separator: " ", omittingEmptySubsequences: false).map { tokens[String($0)] ?? String($0) }.joined(separator: " ")
    }
}

public struct RecentEmotes: Codable, Hashable, Sendable {
    public static let capacity = 24
    public static let quickCount = 8
    public private(set) var items: [PickerEmote]

    public init(items: [PickerEmote] = []) { self.items = Array(items.prefix(Self.capacity)) }

    public var quick: [PickerEmote] { Array(items.prefix(Self.quickCount)) }

    public mutating func record(_ e: PickerEmote) {
        guard !e.locked else { return }
        items.removeAll { $0.id == e.id }
        items.insert(e, at: 0)
        if items.count > Self.capacity { items.removeLast(items.count - Self.capacity) }
    }

    public static func load(_ d: UserDefaults = .standard) -> RecentEmotes {
        guard let data = d.data(forKey: PrefKey.recentEmotes),
              let r = try? JSONDecoder().decode(RecentEmotes.self, from: data) else { return RecentEmotes() }
        return r
    }

    public func save(_ d: UserDefaults = .standard) {
        if let data = try? JSONEncoder().encode(self) { d.set(data, forKey: PrefKey.recentEmotes) }
    }
}

public struct KickEmoteSets: Sendable, Hashable {
    public struct Section: Sendable, Hashable, Identifiable {
        public let id: String
        public let title: String
        public let emotes: [PickerEmote]
        public init(id: String, title: String, emotes: [PickerEmote]) { self.id = id; self.title = title; self.emotes = emotes }
    }

    public let collectibles: [PickerEmote]
    public let global: [PickerEmote]
    public let emoji: [PickerEmote]
    public let channels: [Section]

    public var all: [PickerEmote] { collectibles + global + channels.flatMap(\.emotes) + emoji }

    struct RawSet: Decodable {
        let id: FlexibleID?
        let name: String?
        let slug: String?
        let user: RawUser?
        let emotes: [RawEmote]?
    }
    struct RawUser: Decodable { let username: String? }
    struct RawEmote: Decodable {
        let id: Int
        let name: String
        let subscribers_only: LenientBool?
    }

    public init(collectibles: [PickerEmote] = [], global: [PickerEmote] = [], emoji: [PickerEmote] = [], channels: [Section] = []) {
        self.collectibles = collectibles; self.global = global; self.emoji = emoji; self.channels = channels
    }

    public static func parse(_ data: Data, slug: String? = nil, isSubscriber: Bool = false) -> KickEmoteSets? {
        guard let sets = try? JSONDecoder().decode([RawSet].self, from: data) else { return nil }
        var collectibles: [PickerEmote] = [], global: [PickerEmote] = [], emoji: [PickerEmote] = []
        var active: [Section] = [], others: [Section] = []
        for s in sets {
            let id = s.id?.value ?? ""
            let emotes = s.emotes ?? []
            func plain() -> [PickerEmote] { emotes.map { PickerEmote(name: $0.name, kickID: $0.id, provider: .kick) } }
            switch id {
            case "Collectibles": collectibles += plain()
            case "Global": global += plain()
            case "Emoji": emoji += plain()
            default:
                let isActive = slug.map { s.slug?.caseInsensitiveCompare($0) == .orderedSame } ?? active.isEmpty
                let list = emotes.map { e in
                    PickerEmote(name: e.name, kickID: e.id, provider: .kick,
                                locked: isActive && (e.subscribers_only?.value ?? false) && !isSubscriber)
                }
                guard !list.isEmpty else { continue }
                let section = Section(id: "channel:\(id)", title: s.user?.username ?? s.slug ?? s.name ?? "Channel", emotes: list)
                if isActive { active.append(section) } else { others.append(section) }
            }
        }
        return KickEmoteSets(collectibles: collectibles, global: global, emoji: emoji, channels: active + others)
    }
}

extension EmoteIndex {
    public func pickerEmotes(provider: EmoteProvider) -> [PickerEmote] {
        entries.filter { $0.value.provider == provider }
            .map { PickerEmote(name: $0.key, provider: provider, imageURL: $0.value.url) }
            .sorted { $0.name.localizedCaseInsensitiveCompare($1.name) == .orderedAscending }
    }
}
