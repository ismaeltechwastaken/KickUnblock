import Foundation
#if canImport(FoundationNetworking)
import FoundationNetworking
#endif

public struct KickTVPairing: Equatable, Sendable {
    public let uuid: String
    public let code: String

    public init(uuid: String = UUID().uuidString, code: String = KickTVPairing.randomCode()) {
        self.uuid = uuid; self.code = code
    }

    public static func randomCode() -> String {
        let alphabet = Array("ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789")
        return String((0..<6).map { _ in alphabet.randomElement()! })
    }

    public var loginURL: URL {
        var c = URLComponents(string: "https://kick.com/tv/login")!
        c.queryItems = [URLQueryItem(name: "uuid", value: uuid), URLQueryItem(name: "code", value: code)]
        return c.url!
    }

    public var channel: String { "tv-setup-\(uuid)" }
}

public enum KickTVLink {
    static let realtime = URL(string: "https://tv.kick.com/api/v1/realtime/")!
    public static let setupEvent = #"App\Events\SetupTvEvent"#

    static func post(_ url: URL, _ body: [String: Any]) -> URLRequest {
        var r = URLRequest(url: url)
        r.httpMethod = "POST"
        r.httpShouldHandleCookies = false
        r.setValue("application/json", forHTTPHeaderField: "Content-Type")
        r.setValue("application/json", forHTTPHeaderField: "Accept")
        r.setValue("tvos", forHTTPHeaderField: "x-app-platform")
        r.setValue("appletv", forHTTPHeaderField: "x-kick-app")
        r.httpBody = try? JSONSerialization.data(withJSONObject: body, options: [.sortedKeys])
        return r
    }

    public static func connectionRequest(clientID: String) -> URLRequest {
        post(realtime.appendingPathComponent("connection"), [
            "client": ["id": clientID, "type": "apple-tv"],
            "capabilities": ["accepted_providers": [["provider": "centrifugo"]]],
        ])
    }

    public static func tokenRequest(clientID: String) -> URLRequest {
        post(realtime.appendingPathComponent("auth/connection"), ["client_id": clientID])
    }

    public static func authenticateRequest(_ p: KickTVPairing) -> URLRequest {
        post(URL(string: "https://kick.com/api/tv/link/authenticate/\(p.uuid)")!, ["key": p.code])
    }

    public static func identityRequest(bearer: String) -> URLRequest {
        bearerRequest(KickAccountRequest.identityURL, bearer: bearer)
    }

    public static func bearerRequest(_ url: URL, method: String = "GET", body: Data? = nil, bearer: String) -> URLRequest {
        var r = URLRequest(url: url)
        r.httpMethod = method
        r.httpShouldHandleCookies = false
        r.setValue("application/json", forHTTPHeaderField: "Accept")
        r.setValue("Bearer \(bearer)", forHTTPHeaderField: "Authorization")
        if let body { r.httpBody = body; r.setValue("application/json", forHTTPHeaderField: "Content-Type") }
        return r
    }

    static func object(_ data: Data) -> [String: Any]? { try? JSONSerialization.jsonObject(with: data) as? [String: Any] }

    public static func endpoint(_ data: Data) -> URL? {
        let conns = (object(data)?["data"] as? [String: Any])?["connections"] as? [[String: Any]] ?? []
        let c = conns.first { $0["provider"] as? String == "centrifugo" }?["credentials"] as? [String: Any]
        guard let url = ((c?["url"] ?? c?["endpoint"]) as? String).flatMap(URL.init(string:)), url.scheme == "wss",
              let host = url.host?.lowercased(), host == "kick.com" || host.hasSuffix(".kick.com") else { return nil }
        return url
    }

    public static func realtimeToken(_ data: Data) -> String? {
        (object(data)?["data"] as? [String: Any])?["token"] as? String
    }

    public static func accountToken(_ data: Data) -> String? {
        let o = object(data)
        return (o?["token"] as? String) ?? (o?["data"] as? [String: Any])?["token"] as? String
    }

    public static func records(_ frame: String) -> [String] {
        frame.split(separator: "\n").map(String.init).filter { !$0.isEmpty }
    }

    public static func isApproval(_ record: String, channel: String) -> Bool {
        guard let push = object(Data(record.utf8))?["push"] as? [String: Any], push["channel"] as? String == channel,
              let data = (push["pub"] as? [String: Any])?["data"] as? [String: Any] else { return false }
        return data["event"] as? String == setupEvent
    }
}

public enum KickTVLinkError: Error, Equatable {
    case rejected
    case unavailable
}

public struct KickTVLinkWaiter: Sendable {
    private let session: URLSession
    private let clientID: String

    public init(session: URLSession = .shared, clientID: String = UUID().uuidString.lowercased()) {
        self.session = session; self.clientID = clientID
    }

    public func waitForApproval(_ pairing: KickTVPairing, onReady: @escaping @Sendable () async -> Void) async throws {
        var failures = 0
        while true {
            try Task.checkCancellation()
            do {
                try await listen(pairing, onReady: onReady)
                return
            } catch let e as KickTVLinkError where e == .rejected {
                throw e
            } catch is CancellationError {
                throw CancellationError()
            } catch {
                failures += 1
                if failures >= 4 { throw KickTVLinkError.unavailable }
            }
            try await Task.sleep(nanoseconds: 2_000_000_000)
        }
    }

    private func fetch(_ r: URLRequest) async throws -> Data {
        let (data, resp) = try await session.data(for: r)
        guard (resp as? HTTPURLResponse)?.statusCode == 200 else { throw KickTVLinkError.unavailable }
        return data
    }

    private func listen(_ pairing: KickTVPairing, onReady: @escaping @Sendable () async -> Void) async throws {
        let conn = try await fetch(KickTVLink.connectionRequest(clientID: clientID))
        let tok = try await fetch(KickTVLink.tokenRequest(clientID: clientID))
        guard let url = KickTVLink.endpoint(conn), let token = KickTVLink.realtimeToken(tok) else { throw KickTVLinkError.unavailable }
        let ws = session.webSocketTask(with: url)
        ws.resume()
        defer { ws.cancel(with: .normalClosure, reason: nil) }
        let connect = try JSONSerialization.data(withJSONObject: ["id": 1, "connect": ["token": token, "name": "kickunblocktv"]])
        try await ws.send(.string(String(decoding: connect, as: UTF8.self)))
        var pong = false
        var silence: UInt64 = 30
        while true {
            let frame = try await receive(ws, within: silence)
            for record in KickTVLink.records(frame) {
                if record == "{}" {
                    if pong { try await ws.send(.string("{}")) }
                    continue
                }
                if KickTVLink.isApproval(record, channel: pairing.channel) { return }
                guard let o = KickTVLink.object(Data(record.utf8)), let id = o["id"] as? Int else { continue }
                if o["error"] != nil { throw id == 2 ? KickTVLinkError.rejected : KickTVLinkError.unavailable }
                if id == 1, let c = o["connect"] as? [String: Any] {
                    pong = c["pong"] as? Bool ?? false
                    let ping = (c["ping"] as? Int).flatMap { (1...300).contains($0) ? $0 : nil }
                    silence = UInt64(ping.map { $0 * 2 + 10 } ?? 60)
                    let subscribe = try JSONSerialization.data(withJSONObject: ["id": 2, "subscribe": ["channel": pairing.channel]])
                    try await ws.send(.string(String(decoding: subscribe, as: UTF8.self)))
                } else if id == 2, o["subscribe"] != nil {
                    await onReady()
                }
            }
        }
    }

    private func receive(_ ws: URLSessionWebSocketTask, within seconds: UInt64) async throws -> String {
        try await withThrowingTaskGroup(of: String?.self) { group in
            group.addTask {
                if case .string(let s) = try await ws.receive() { return s }
                return ""
            }
            group.addTask {
                try await Task.sleep(nanoseconds: seconds * 1_000_000_000)
                ws.cancel(with: .goingAway, reason: nil)
                return nil
            }
            defer { group.cancelAll() }
            guard let first = try await group.next(), let frame = first else { throw KickTVLinkError.unavailable }
            return frame
        }
    }
}
