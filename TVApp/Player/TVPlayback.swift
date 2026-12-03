import AVFoundation
import UIKit
import KickUnblockCore

@MainActor
final class TVPlayback: ObservableObject {
    let player = AVPlayer()
    @Published private(set) var variants: [HLSVariant] = []
    @Published private(set) var selectedHeight: Int?
    @Published private(set) var failure: String?
    @Published private(set) var ended = false
    @Published private(set) var waiting = false
    @Published private(set) var resolving = false

    private let web = KickWebClient()
    private var request: PlayRequest?
    private var url: URL?
    private var statusObservation: NSKeyValueObservation?
    private var timeObservation: NSKeyValueObservation?
    private var itemObservers: [NSObjectProtocol] = []
    private var work: Task<Void, Never>?
    private var retries = 0
    private var playingSince: Date?
    private var lastPlayingSpan: TimeInterval = 0
    private let loader = LowLatencyPlaylistLoader()
    private var presence: KickViewerPresence?
    private var autoHeight: Int?
    private var stalls: [Date] = []

    init() {
        timeObservation = player.observe(\.timeControlStatus) { [weak self] _, _ in
            Task { @MainActor in self?.timeControlChanged() }
        }
    }

    func start(_ request: PlayRequest, presence: KickViewerPresence) {
        self.presence = presence
        self.request = request
        url = request.url
        ended = false
        failure = nil
        variants = []
        autoHeight = nil
        stalls = []
        retries = 0
        try? AVAudioSession.sharedInstance().setCategory(.playback, mode: .moviePlayback)
        try? AVAudioSession.sharedInstance().setActive(true)
        let saved = UserDefaults.standard.integer(forKey: TVPrefKey.quality)
        selectedHeight = saved > 0 ? saved : nil
        if request.kind == .vod { load() }
        resolving = request.kind == .live
        work = Task { [weak self] in
            let found = await Self.fetchVariants(request.url)
            guard let self, !Task.isCancelled, self.request?.id == request.id else { return }
            self.variants = found ?? []
            if request.kind == .live {
                self.load()
            } else if let item = self.player.currentItem {
                self.apply(to: item)
            }
        }
    }

    func stop() {
        Task { [presence] in await presence?.stop() }
        request = nil
        work?.cancel(); work = nil
        statusObservation = nil
        removeItemObservers()
        resolving = false
        player.pause()
        player.replaceCurrentItem(with: nil)
        try? AVAudioSession.sharedInstance().setActive(false, options: .notifyOthersOnDeactivation)
    }

    func togglePlay() {
        if player.timeControlStatus == .paused { player.play() } else { player.pause() }
    }

    func retry() {
        guard let request else { return }
        retries = 0
        failure = nil
        if request.kind == .live { recover(from: player.currentItem, after: 0, whileWaiting: false) } else { load() }
    }

    func select(height: Int?) {
        selectedHeight = height
        UserDefaults.standard.set(height ?? 0, forKey: TVPrefKey.quality)
        if request?.kind == .live {
            autoHeight = nil
            work?.cancel()
            let paused = player.timeControlStatus == .paused
            load()
            if paused { player.pause() }
        } else if let item = player.currentItem {
            apply(to: item)
        }
    }

    private var liveVariant: HLSVariant? {
        let cap = selectedHeight ?? autoHeight ?? 1080
        return variants.first { ($0.height ?? 0) <= cap } ?? variants.last
    }

    // MARK: item

    private func load() {
        guard let request, let url, !ended else { return }
        let item: AVPlayerItem
        if request.kind == .live, let v = liveVariant {
            let asset = AVURLAsset(url: LowLatencyPlaylistLoader.wrap(v.uri))
            asset.resourceLoader.setDelegate(loader, queue: loader.queue)
            item = AVPlayerItem(asset: asset)
        } else {
            item = AVPlayerItem(url: url)
            apply(to: item)
        }
        item.externalMetadata = metadata(request)
        if request.kind == .live {
            item.preferredForwardBufferDuration = 0
            item.automaticallyPreservesTimeOffsetFromLive = true
        }
        statusObservation = item.observe(\.status) { [weak self] item, _ in
            Task { @MainActor in self?.statusChanged(item) }
        }
        removeItemObservers()
        observe(item, AVPlayerItem.failedToPlayToEndTimeNotification) { $0.failed($1) }
        if request.kind == .live {
            observe(item, AVPlayerItem.playbackStalledNotification) { $0.stalled($1) }
            observe(item, AVPlayerItem.didPlayToEndTimeNotification) { $0.finish($1) }
        }
        player.replaceCurrentItem(with: item)
        player.play()
    }

    private func observe(_ item: AVPlayerItem, _ name: Notification.Name, _ handler: @escaping (TVPlayback, AVPlayerItem) -> Void) {
        itemObservers.append(NotificationCenter.default.addObserver(forName: name, object: item, queue: .main) { [weak self, weak item] _ in
            Task { @MainActor in
                guard let self, let item, item === self.player.currentItem else { return }
                handler(self, item)
            }
        })
    }

    private func removeItemObservers() {
        itemObservers.forEach(NotificationCenter.default.removeObserver)
        itemObservers = []
    }

    private func finish(_ item: AVPlayerItem?) {
        guard request != nil, !ended, item === player.currentItem else { return }
        work?.cancel(); work = nil
        player.pause()
        ended = true
    }

    private func timeControlChanged() {
        let status = player.timeControlStatus
        waiting = status == .waitingToPlayAtSpecifiedRate
        updatePresence(status)
        if status == .playing {
            resolving = false
            playingSince = playingSince ?? Date()
        } else if let since = playingSince {
            lastPlayingSpan = Date().timeIntervalSince(since)
            playingSince = nil
        }
    }

    private func updatePresence(_ status: AVPlayer.TimeControlStatus) {
        guard let presence, let request, request.kind == .live, let channel = request.chat?.channelID else { return }
        switch status {
        case .playing: Task { await presence.start(channelID: channel, livestreamID: request.livestreamID) }
        case .paused: Task { await presence.stop() }
        default: break
        }
    }

    private func statusChanged(_ item: AVPlayerItem) {
        guard item === player.currentItem else { return }
        switch item.status {
        case .readyToPlay: failure = nil
        case .failed: failed(item)
        default: break
        }
    }

    private func failed(_ item: AVPlayerItem) {
        guard let request, item === player.currentItem, !ended, failure == nil else { return }
        guard request.kind == .live else {
            failure = "Couldn't load this video. Try again."
            return
        }
        recover(from: item, after: 2, whileWaiting: false)
    }

    private func stalled(_ item: AVPlayerItem) {
        let now = Date()
        stalls = stalls.filter { now.timeIntervalSince($0) < 60 } + [now]
        if selectedHeight == nil, stalls.count >= 2, let current = liveVariant?.height,
           let lower = variants.first(where: { ($0.height ?? 0) < current }) {
            stalls = []
            autoHeight = lower.height
            work?.cancel()
            load()
            return
        }
        recover(from: item, after: 10, whileWaiting: true)
    }

    // MARK: recovery

    private enum LiveState { case live(URL), ended, unknown }

    private func recover(from item: AVPlayerItem?, after seconds: UInt64, whileWaiting: Bool) {
        guard let id = request?.id, !ended else { return }
        if lastPlayingSpan >= 30 { retries = 0 }
        lastPlayingSpan = 0
        work?.cancel()
        work = Task { [weak self] in
            try? await Task.sleep(nanoseconds: seconds * 1_000_000_000)
            guard let self else { return }
            @MainActor func current() -> Bool {
                !Task.isCancelled && self.request?.id == id && self.player.currentItem === item
                    && (!whileWaiting || self.player.timeControlStatus == .waitingToPlayAtSpecifiedRate)
            }
            guard current() else { return }
            guard self.retries < 3 else {
                self.resolving = false
                self.failure = "This livestream is temporarily unavailable. Try again."
                Task { [presence = self.presence] in await presence?.stop() }
                return
            }
            self.retries += 1
            self.resolving = true
            let state = await self.liveState()
            guard current() else { return }
            switch state {
            case .ended:
                self.finish(item)
                return
            case .live(let fresh):
                let found = await Self.fetchVariants(fresh)
                guard current() else { return }
                self.url = fresh
                self.variants = found ?? []
            case .unknown: break
            }
            self.load()
        }
    }

    private func liveState() async -> LiveState {
        guard let slug = request?.slug else { return .unknown }
        let expected = request?.livestreamID
        func check() async -> LiveState {
            guard let c = try? await web.channel(slug) else { return .unknown }
            guard let live = c.livestream, c.isLive else { return .ended }
            if let expected, live.id != expected { return .ended }
            return c.hlsURL.map(LiveState.live) ?? .unknown
        }
        let first = await check()
        guard case .ended = first else { return first }
        try? await Task.sleep(nanoseconds: 3_000_000_000)
        return Task.isCancelled ? .unknown : await check()
    }

    // MARK: variants

    private func apply(to item: AVPlayerItem) {
        guard let h = selectedHeight, let v = variants.filter({ !$0.isAudioOnly && ($0.height ?? 0) <= h }).max(by: { $0.bandwidth < $1.bandwidth }) else {
            item.preferredPeakBitRate = 0
            item.preferredMaximumResolution = .zero
            return
        }
        item.preferredPeakBitRate = Double(v.bandwidth)
        if let w = v.width, let vh = v.height { item.preferredMaximumResolution = CGSize(width: w, height: vh) }
    }

    private static func fetchVariants(_ url: URL) async -> [HLSVariant]? {
        guard let (data, resp) = try? await URLSession.shared.data(from: url),
              (resp as? HTTPURLResponse)?.statusCode == 200 else { return nil }
        let parsed = M3U8MasterParser.parse(String(decoding: data, as: UTF8.self), base: resp.url ?? url).filter { !$0.isAudioOnly && $0.height != nil }
        var seen = Set<Int>()
        return parsed.sorted { ($0.height ?? 0, $0.frameRate ?? 0) > ($1.height ?? 0, $1.frameRate ?? 0) }.filter { seen.insert($0.height ?? 0).inserted }
    }

    private func metadata(_ r: PlayRequest) -> [AVMetadataItem] {
        func item(_ id: AVMetadataIdentifier, _ value: String) -> AVMetadataItem {
            let m = AVMutableMetadataItem()
            m.identifier = id
            m.value = value as NSString
            m.extendedLanguageTag = "und"
            return m
        }
        return [item(.commonIdentifierTitle, r.title), item(.iTunesMetadataTrackSubTitle, r.subtitle)]
    }
}
