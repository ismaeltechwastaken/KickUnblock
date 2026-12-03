import Foundation

public struct ChatRoomSettings: Equatable, Sendable {
    public var slowModeSeconds: Int?
    public var followersOnlySeconds: Int?
    public var subscribersOnly = false
    public var emotesOnly = false
    public var accountAgeSeconds: Int?

    public init(slowModeSeconds: Int? = nil, followersOnlySeconds: Int? = nil, subscribersOnly: Bool = false, emotesOnly: Bool = false,
                accountAgeSeconds: Int? = nil) {
        self.slowModeSeconds = slowModeSeconds; self.followersOnlySeconds = followersOnlySeconds
        self.subscribersOnly = subscribersOnly; self.emotesOnly = emotesOnly; self.accountAgeSeconds = accountAgeSeconds
    }

    public static func url(channelID: Int) -> URL {
        URL(string: "https://mobile.kick.com/api/v1/channels/\(channelID)/chat/settings")!
    }

    public static func parse(_ data: Data) -> ChatRoomSettings? {
        guard let root = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
              let d = root["data"] as? [String: Any] else { return nil }
        func mode(_ key: String) -> [String: Any]? {
            guard let m = d[key] as? [String: Any], m["enabled"] as? Bool == true else { return nil }
            return m
        }
        func seconds(_ m: [String: Any]?) -> Int? { m.map { ($0["duration_seconds"] as? Int) ?? 0 } }
        return ChatRoomSettings(slowModeSeconds: seconds(mode("slow_mode")),
                                followersOnlySeconds: seconds(mode("followers_only_mode")),
                                subscribersOnly: mode("subscribers_only_mode") != nil,
                                emotesOnly: mode("emotes_only_mode") != nil,
                                accountAgeSeconds: seconds(mode("minimum_account_age")))
    }
}

public struct ChannelViewerStatus: Equatable, Sendable {
    public var isFollowing = false
    public var followingSince: Date?
    public var isSubscriber = false
    public var isPrivileged = false

    public init(isFollowing: Bool = false, followingSince: Date? = nil, isSubscriber: Bool = false, isPrivileged: Bool = false) {
        self.isFollowing = isFollowing; self.followingSince = followingSince
        self.isSubscriber = isSubscriber; self.isPrivileged = isPrivileged
    }

    public static func parse(_ data: Data) -> ChannelViewerStatus? {
        guard let o = try? JSONSerialization.jsonObject(with: data) as? [String: Any] else { return nil }
        return ChannelViewerStatus(isFollowing: o["is_following"] as? Bool ?? false,
                                   followingSince: KickWebDate.parse(o["following_since"] as? String),
                                   isSubscriber: o["subscription"] is [String: Any],
                                   isPrivileged: o["is_broadcaster"] as? Bool == true || o["is_moderator"] as? Bool == true)
    }

    public func followWait(_ settings: ChatRoomSettings, now: Date = Date()) -> TimeInterval? {
        guard isFollowing, !isPrivileged, let need = settings.followersOnlySeconds, need > 0, let since = followingSince else { return nil }
        let left = since.addingTimeInterval(TimeInterval(need)).timeIntervalSince(now)
        return left > 0 ? left : nil
    }
}

public enum ChatDuration {
    public static func text(seconds: Int) -> String {
        let units: [(Int, String)] = [(604_800, "week"), (86_400, "day"), (3_600, "hour"), (60, "minute"), (1, "second")]
        let (size, name) = units.first { seconds >= $0.0 && (seconds % $0.0 == 0 || seconds / $0.0 >= 2) } ?? (1, "second")
        let n = max(1, seconds / size)
        return "\(n) \(name)\(n == 1 ? "" : "s")"
    }
}

public enum KickChatSendError {
    public static let title = "Error"
    public static let generic = "We encountered an issue sending your message. Please retry."
    public static let tooLong = "Your message is too long. Please shorten it"
    public static let slowMode = "Please, wait for the slow mode cooldown to finish before sending another message"

    public static func followCooldown(seconds: Int) -> String {
        "You must follow the channel for at least \(ChatDuration.text(seconds: seconds)) before you can chat"
    }

    public static func message(code: String, settings: ChatRoomSettings? = nil) -> String? {
        switch code.trimmingCharacters(in: .whitespacesAndNewlines).uppercased() {
        case "FOLLOWERS_ONLY_ERROR", "NOT_FOLLOWING": return "Only followers can send messages in this channel"
        case "FOLLOW_COOLDOWN":
            guard let s = settings?.followersOnlySeconds, s > 0 else { return "Only followers can send messages in this channel" }
            return followCooldown(seconds: s)
        case "SLOW_MODE_ERROR", "SLOW_MODE_COOLDOWN": return slowMode
        case "SUBSCRIBERS_ONLY_ERROR", "NOT_SUBSCRIBED": return "Only subscribers can send messages in this channel"
        case "EMOTES_ONLY_ERROR", "ONLY_EMOTES_ALLOWED": return "Emote only chat enabled. Please remove text"
        case "BANNED_ERROR", "BANNED_ACCOUNT": return "You are banned from this channel"
        case "TIMED_OUT_ACCOUNT": return "You are timed out from this channel"
        case "ACCOUNT_AGE_MODE_ERROR", "RESTRICTED_ACCOUNT_AGE":
            guard let s = settings?.accountAgeSeconds, s > 0 else { return "Your account is too new to chat in this channel" }
            return "Age of account must be at least \(ChatDuration.text(seconds: s)) old to chat"
        case "RATE_LIMIT_ERROR", "RATE_LIMITED": return "You've exceeded the rate limit. Please wait a moment before sending another message"
        case "SUBSCRIBERS_ONLY_EMOTE_ERROR": return "Your message contains emotes that can be used only by subscribers"
        case "FOREIGN_CHANNEL_EMOTE_ERROR": return "This emote can only be used at the channel it belongs to"
        case "INVALID_EMOTE_ERROR": return "Your message contains invalid emotes"
        case "MAX_SPECIAL_CHARS_ERROR": return "Your message contains too much special characters"
        case "NO_LINKS_ERROR": return "This chatroom doesn't allow sending links"
        case "ORIGINAL_MESSAGE_NOT_FOUND_ERROR": return "The message you're referring to couldn't be found"
        case "EMPTY_MESSAGE": return "Message cannot be empty."
        case "MESSAGE_CONTENT_LENGTH_ERROR", "LONG_MESSAGE": return tooLong
        default: return nil
        }
    }
}
