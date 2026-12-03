import Foundation

public actor KickViewerPresence {
    public static let clientToken = "f3a7c8b1e5d9246aa8f6b37d5c8e9a2fd4e1c0abf79d3826b4c5e7a9d8f2b6c3"
    static let tokenURL = URL(string: "https://websockets.kick.com/viewer/v1/token")!
    static let connectURL = "wss://websockets.kick.com/viewer/v1/connect"

    private let headers: @Sendable () async -> [String: String]
    private var task: Task<Void, Never>?
    private var current: (channel: Int, livestream: Int?)?

    public init(headers: @escaping @Sendable () async -> [String: String] = { [:] }) {
        self.headers = headers
    }

    public func start(channelID: Int, livestreamID: Int?) {
        if let current, current.channel == channelID, current.livestream == livestreamID, task != nil { return }
        task?.cancel()
        current = (channelID, livestreamID)
        let headers = headers
        task = Task {
            var delay: UInt64 = 2
            while !Task.isCancelled {
                let began = Date()
                await Self.session(channelID: channelID, livestreamID: livestreamID, headers: await headers())
                if Date().timeIntervalSince(began) > 60 { delay = 2 }
                try? await Task.sleep(nanoseconds: delay * 1_000_000_000)
                delay = min(delay * 2, 60)
            }
        }
    }

    public func stop() {
        task?.cancel()
        task = nil
        current = nil
    }

    static func session(channelID: Int, livestreamID: Int?, headers: [String: String]) async {
        var req = URLRequest(url: tokenURL)
        req.setValue(clientToken, forHTTPHeaderField: "X-CLIENT-TOKEN")
        req.setValue("application/json", forHTTPHeaderField: "Accept")
        for (k, v) in headers { req.setValue(v, forHTTPHeaderField: k) }
        guard let (data, resp) = try? await URLSession.shared.data(for: req),
              (resp as? HTTPURLResponse)?.statusCode == 200,
              let token = (try? JSONDecoder().decode(TokenResponse.self, from: data))?.data.token,
              var c = URLComponents(string: connectURL) else { return }
        c.queryItems = [URLQueryItem(name: "token", value: token)]
        guard let url = c.url else { return }
        let ws = URLSession.shared.webSocketTask(with: url)
        ws.resume()
        let drain = Task { while (try? await ws.receive()) != nil {} }
        defer {
            drain.cancel()
            ws.cancel(with: .normalClosure, reason: nil)
        }
        do {
            try await ws.send(.string(handshake(channelID: channelID)))
            var tick = 0
            while !Task.isCancelled {
                if tick % 4 == 0, let livestreamID { try await ws.send(.string(watchEvent(channelID: channelID, livestreamID: livestreamID))) }
                try await ws.send(.string(#"{"type":"ping"}"#))
                try await Task.sleep(nanoseconds: 30_000_000_000)
                tick += 1
            }
        } catch {}
    }

    static func handshake(channelID: Int) -> String {
        #"{"type":"channel_handshake","data":{"message":{"channelId":"\#(channelID)"}}}"#
    }

    static func watchEvent(channelID: Int, livestreamID: Int) -> String {
        #"{"type":"user_event","data":{"message":{"name":"tracking.user.watch.livestream","channel_id":\#(channelID),"livestream_id":\#(livestreamID)}}}"#
    }

    struct TokenResponse: Decodable {
        struct Payload: Decodable { let token: String }
        let data: Payload
    }
}
