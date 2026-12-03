import SwiftUI
import KickUnblockCore

@MainActor
final class TVAccount: ObservableObject {
    enum SignIn: Equatable { case idle, preparing, waiting(KickTVPairing), loggingIn, failed }
    private enum Check { case valid(KickIdentity), invalid, unknown }

    @Published private(set) var identity: KickIdentity?
    @Published private(set) var signIn: SignIn = .idle
    @Published private(set) var restoring = false
    private var token: String?
    private var attempt: UUID?
    private var task: Task<Void, Never>?
    private static let tokenKey = "kick-token"

    init() {
        token = TVKeychain.read(Self.tokenKey)
        Task { await refreshIdentity() }
    }

    var isSignedIn: Bool { identity != nil }
    var headers: [String: String] { identity != nil ? token.map { ["Authorization": "Bearer \($0)"] } ?? [:] : [:] }

    // MARK: sign in

    func beginSignIn() {
        task?.cancel()
        let id = UUID()
        let pairing = KickTVPairing()
        attempt = id
        signIn = .preparing
        task = Task { [weak self] in
            do {
                try await KickTVLinkWaiter().waitForApproval(pairing) { [weak self] in
                    await MainActor.run { if self?.attempt == id { self?.signIn = .waiting(pairing) } }
                }
                try await self?.redeem(pairing, attempt: id)
            } catch is CancellationError {
            } catch {
                guard let self, self.attempt == id else { return }
                self.signIn = .failed
            }
        }
    }

    func cancelSignIn() {
        attempt = nil
        task?.cancel(); task = nil
        signIn = .idle
    }

    private func redeem(_ pairing: KickTVPairing, attempt id: UUID) async throws {
        guard attempt == id else { throw CancellationError() }
        signIn = .loggingIn
        let (data, resp) = try await URLSession.shared.data(for: KickTVLink.authenticateRequest(pairing))
        guard attempt == id, !Task.isCancelled else { throw CancellationError() }
        guard (resp as? HTTPURLResponse)?.statusCode == 200, let fresh = KickTVLink.accountToken(data) else { throw URLError(.userAuthenticationRequired) }
        guard case .valid(let me) = await check(fresh) else { throw URLError(.userAuthenticationRequired) }
        guard attempt == id, !Task.isCancelled else { throw CancellationError() }
        guard TVKeychain.write(fresh, account: Self.tokenKey) else { throw URLError(.cannotCreateFile) }
        token = fresh
        identity = me
        signIn = .idle
        attempt = nil
        task = nil
    }

    // MARK: session

    func signOut() {
        cancelSignIn()
        if !TVKeychain.delete(Self.tokenKey) { _ = TVKeychain.delete(Self.tokenKey) }
        token = nil
        identity = nil
    }

    func refreshIdentity() async {
        guard let saved = token, !restoring else { return }
        restoring = true
        defer { restoring = false }
        let result = await check(saved)
        guard token == saved else { return }
        switch result {
        case .valid(let me): identity = me
        case .invalid: if attempt == nil { signOut() }
        case .unknown: break
        }
    }

    private func check(_ bearer: String) async -> Check {
        guard let (data, resp) = try? await URLSession.shared.data(for: KickTVLink.identityRequest(bearer: bearer)),
              let status = (resp as? HTTPURLResponse)?.statusCode else { return .unknown }
        if status == 401 || status == 403 { return .invalid }
        guard status == 200 else { return .unknown }
        if let me = KickIdentity.parse(data) { return .valid(me) }
        return (try? JSONSerialization.jsonObject(with: data)) is [String: Any] ? .invalid : .unknown
    }

    private func rejected(_ error: Error) async {
        if case KickAccountError.notSignedIn = error { await refreshIdentity() }
    }

    // MARK: account requests

    private func authorized(_ url: URL, method: String = "GET", body: Data? = nil) async throws -> Data {
        guard identity != nil, let token else { throw KickAccountError.notSignedIn }
        let r = KickTVLink.bearerRequest(url, method: method, body: body, bearer: token)
        let (data, resp) = try await URLSession.shared.data(for: r)
        let http = resp as? HTTPURLResponse
        do {
            try KickAccountResponse.check(status: http?.statusCode ?? 0, contentType: http?.value(forHTTPHeaderField: "Content-Type"),
                                          body: data, url: url)
        } catch {
            await rejected(error)
            throw error
        }
        return data
    }

    func send(_ text: String, chatroomID: Int) async throws {
        let body = try JSONEncoder().encode(KickWebSendMessage(content: text))
        _ = try await authorized(KickAccountEndpoint.sendMessage(chatroomID: chatroomID).url, method: "POST", body: body)
    }

    func followedChannels() async throws -> [FollowedChannel] {
        var out: [FollowedChannel] = []
        var seen: Set<String> = []
        var cursor: String?
        while true {
            let page = FollowedChannelsParser.parse(try await authorized(KickAccountEndpoint.followed(cursor: cursor).url))
            out += page.channels
            guard let next = page.nextCursor, seen.insert(next).inserted else { return out }
            cursor = next
        }
    }
}
