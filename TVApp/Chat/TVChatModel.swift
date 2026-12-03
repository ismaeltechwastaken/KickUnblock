import SwiftUI
import KickUnblockCore

@MainActor
final class TVChatModel: ObservableObject {
    @Published private(set) var messages: [ChatMessage] = []
    @Published private(set) var status: ChatConnectionStatus = .idle

    private static let maxMessages = 150
    private var transport: ChatTransport?
    private(set) var target: ChatTarget?
    private var emoteSession = ChatEmoteSession()
    private var filter = ChatFilter(settings: ChatFilterSettings())
    private var deduper = MessageDeduper()
    private var pending: [ChatStreamEvent] = []
    private var flushTask: Task<Void, Never>?
    private var historyTask: Task<Void, Never>?

    private var kickEmotes: Bool { UserDefaults.standard.bool(PrefKey.emotesKick, default: TweakDefault.emotesKick) }
    private var sevenTV: Bool { UserDefaults.standard.bool(PrefKey.emotes7TV, default: TweakDefault.emotes7TV) }

    func start(_ target: ChatTarget, globalEmotes: EmoteIndex) {
        guard self.target != target else { return }
        stop()
        self.target = target
        let generation = emoteSession.begin(globalEmotes)
        let t = KickPusherTransport(key: UserDefaults.standard.string(forKey: PrefKey.pusherKey),
                                    cluster: UserDefaults.standard.string(forKey: PrefKey.pusherCluster))
        t.onStatus = { [weak self, weak t] s in
            Task { @MainActor in
                guard let self, let t, self.transport === t else { return }
                self.status = s
            }
        }
        t.onEvent = { [weak self, weak t] ev in
            Task { @MainActor in
                guard let self, let t, self.transport === t else { return }
                self.enqueue(ev)
            }
        }
        transport = t
        let wantsSevenTV = sevenTV
        historyTask = Task { [weak self] in
            async let channel: SevenTVChannel = {
                guard wantsSevenTV, let uid = target.broadcasterUserID else { return .empty }
                return await SevenTV.fetchChannel(kickUserID: uid)
            }()
            async let recent: [IncomingChat] = {
                guard let id = target.channelID else { return [] }
                return await ChatHistory.fetchRecent(channelID: id)
            }()
            let c = await channel
            self?.useEmotes(c.index, for: target, generation: generation)
            let r = await recent
            guard !Task.isCancelled else { return }
            self?.insertHistory(r, for: target)
        }
        t.connect(target)
    }

    func stop() {
        historyTask?.cancel(); historyTask = nil
        flushTask?.cancel(); flushTask = nil
        transport?.disconnect()
        transport = nil
        target = nil
        pending = []
        messages = []
        deduper.reset()
        emoteSession.end()
        status = .idle
    }

    private func useEmotes(_ index: EmoteIndex, for t: ChatTarget, generation: UInt64) {
        guard target == t, emoteSession.accept(channel: index, for: generation) else { return }
        var cache: [String: ChatMessage] = [:]
        messages = emoteSession.hydrate(messages, cache: &cache)
    }

    private func insertHistory(_ recent: [IncomingChat], for t: ChatTarget) {
        guard target == t, !recent.isEmpty else { return }
        var older: [ChatMessage] = []
        for c in recent where deduper.insert(c.id) {
            let m = ChatMessage(c, emotes: emoteSession.index, kickEmotes: kickEmotes)
            if filter.allows(m) { older.append(m) }
        }
        guard !older.isEmpty else { return }
        messages = ChatTimeline.merge(existing: messages, history: older, limit: Self.maxMessages)
    }

    private func enqueue(_ ev: ChatStreamEvent) {
        pending.append(ev)
        guard flushTask == nil else { return }
        flushTask = Task { @MainActor [weak self] in
            try? await Task.sleep(nanoseconds: 250_000_000)
            guard !Task.isCancelled else { return }
            self?.flush()
        }
    }

    private func flush() {
        flushTask = nil
        guard !pending.isEmpty else { return }
        var list = messages
        for ev in pending {
            switch ev {
            case .message(let c):
                guard deduper.insert(c.id) else { continue }
                let m = ChatMessage(c, emotes: emoteSession.index, kickEmotes: kickEmotes)
                if filter.allows(m) { list.append(m) }
            case .system(let id, let text):
                let m = ChatMessage.system(id: id, text: text)
                if filter.allows(m) { list.append(m) }
            case .deleted(let id):
                list.removeAll { $0.id == id }
            case .userBanned(let uid, let name):
                list.removeAll { m in (uid != nil && m.userID == uid) || (name.map { m.username.caseInsensitiveCompare($0) == .orderedSame } ?? false) }
            case .cleared:
                list.removeAll()
            case .roomUpdated:
                break
            }
        }
        pending.removeAll()
        if list.count > Self.maxMessages { list.removeFirst(list.count - Self.maxMessages) }
        messages = list
    }
}
