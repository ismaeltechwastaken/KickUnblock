import SwiftUI
import KickUnblockCore

struct TVChatPanel: View {
    @ObservedObject var chat: TVChatModel
    @ObservedObject var account: TVAccount
    @State private var draft = ""
    @State private var sending = false
    @State private var notice: String?
    @State private var showQR = false
    @AppStorage(TVPrefKey.chatFontSize) private var fontSize = TweakDefault.chatFontSize
    @AppStorage(PrefKey.animateEmotes) private var animateEmotes = TweakDefault.animateEmotes

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack {
                Text("Chat").font(.headline)
                Spacer()
                statusDot
            }
            .padding(.horizontal, 28).padding(.top, 40).padding(.bottom, 16)
            Divider().overlay(Color.white.opacity(0.08))
            ScrollViewReader { proxy in
                ScrollView {
                    LazyVStack(alignment: .leading, spacing: fontSize * 0.45) {
                        if chat.messages.isEmpty {
                            Text("Welcome to the chat room!").font(.system(size: fontSize)).foregroundStyle(.kuSecondary)
                        }
                        ForEach(chat.messages) { m in
                            TVChatRow(message: m, fontSize: fontSize, animateEmotes: animateEmotes).id(m.id)
                        }
                    }
                    .padding(.horizontal, 28).padding(.vertical, 16)
                }
                .scrollIndicators(.hidden)
                .focusable(false)
                .onChange(of: chat.messages.last?.id) { _, id in
                    guard let id else { return }
                    proxy.scrollTo(id, anchor: .bottom)
                }
            }
            composer.padding(.horizontal, 28).padding(.vertical, 20)
        }
        .frame(maxHeight: .infinity)
        .background(Color(hex: "#0E0E10"))
        .fullScreenCover(isPresented: $showQR) { chatQR }
    }

    @ViewBuilder private var composer: some View {
        VStack(alignment: .leading, spacing: 10) {
            if let notice {
                Text(notice).font(.caption2).foregroundStyle(.orange).fixedSize(horizontal: false, vertical: true)
                    .task(id: notice) {
                        do { try await Task.sleep(nanoseconds: 4_000_000_000) } catch { return }
                        if self.notice == notice { self.notice = nil }
                    }
            }
            if account.isSignedIn, chat.target?.chatroomID != nil {
                TextField("Send a message", text: $draft)
                    .disabled(sending)
                    .onSubmit { send() }
                    .accessibilityIdentifier("tv-chat-field")
            }
            if chat.target != nil {
                Button("Join the Chat") { showQR = true }
                    .accessibilityIdentifier("tv-chat-join")
            }
        }
    }

    private var chatQR: some View {
        VStack(spacing: 40) {
            if let slug = chat.target?.slug, let url = URL(string: "https://kick.com/\(slug)?chat=true") {
                QRCodeImage(text: url.absoluteString)
                    .frame(width: 420, height: 420)
                    .padding(24)
                    .background(Color.white, in: RoundedRectangle(cornerRadius: 24))
            }
            Text("Scan the QR code with the camera on your phone to send a message")
                .font(.headline).multilineTextAlignment(.center).frame(maxWidth: 900)
            if !account.isSignedIn {
                Text("Or sign in under Settings to chat from your Apple TV.").foregroundStyle(.kuSecondary)
            }
            Button("Done") { showQR = false }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Color.kuBackground.ignoresSafeArea())
    }

    private func send() {
        let text = draft.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !text.isEmpty, !sending, let room = chat.target?.chatroomID else { return }
        guard text.count <= 500 else { notice = KickChatSendError.tooLong; return }
        sending = true
        Task {
            defer { sending = false }
            do {
                try await account.send(text, chatroomID: room)
                draft = ""
            } catch KickAccountError.refused(_, let code?) {
                notice = KickChatSendError.message(code: code) ?? KickChatSendError.generic
            } catch {
                notice = KickChatSendError.generic
            }
        }
    }

    @ViewBuilder private var statusDot: some View {
        switch chat.status {
        case .connected: Circle().fill(Color.kuAccent).frame(width: 14, height: 14)
        case .connecting: ProgressView().scaleEffect(0.6)
        case .failed: Image(systemName: "exclamationmark.triangle.fill").foregroundStyle(.yellow)
        case .idle: EmptyView()
        }
    }
}

struct TVChatRow: View {
    let message: ChatMessage
    let fontSize: Double
    var animateEmotes = true
    @State private var images: [URL: UIImage] = [:]
    @State private var failed: Set<URL> = []

    private var emoteHeight: Double { fontSize * 1.6 }
    private var badgeHeight: Double { fontSize * 1.05 }

    private var hasEmotes: Bool {
        message.segments.contains { if case .text = $0 { return false } else { return true } }
    }

    var body: some View {
        if message.isSystem {
            Text(message.plainText)
                .font(.system(size: fontSize, weight: .semibold))
                .foregroundStyle(.kuAccent)
                .padding(10).frame(maxWidth: .infinity, alignment: .leading)
                .background(Color.kuAccent.opacity(0.1), in: RoundedRectangle(cornerRadius: 8))
        } else {
            VStack(alignment: .leading, spacing: 4) {
                if let reply = message.replyPreview {
                    Text("Replying to \(reply)").font(.system(size: fontSize * 0.75)).foregroundStyle(.kuSecondary).lineLimit(1)
                }
                if animateEmotes && hasEmotes {
                    flowLine
                } else {
                    composed.font(.system(size: fontSize)).fixedSize(horizontal: false, vertical: true)
                        .task(id: message.segments) { await loadStills() }
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
    }

    private var header: Text {
        var t = Text("")
        for b in message.badges.prefix(4) {
            let badge = Text(Image(uiImage: BadgeArt.image(ChatBadgeKind(type: b.type), size: badgeHeight))).baselineOffset(-fontSize * 0.18)
            t = Text("\(t)\(badge) ")
        }
        let name = Text(message.username).bold().foregroundColor(readableNameColor(message.colorHex) ?? .kuAccent)
        return Text("\(t)\(name):")
    }

    private var composed: Text {
        var t = Text("\(header) ")
        for piece in ChatSegment.stacked(message.segments) {
            switch piece {
            case .text(let s): t = Text("\(t)\(s)")
            case .emote(let base, let overlays):
                let image = images[base.url] ?? EmoteDataCache.shared.cached(key: EmoteCacheKey.make(url: base.url, provider: base.provider))?.still
                let part = image.map { Text(Image(uiImage: $0.scaled(toHeight: emoteHeight))).baselineOffset(-fontSize * 0.3) }
                    ?? (failed.contains(base.url)
                        ? Text(([base] + overlays).map(\.name).joined(separator: " ")).foregroundColor(.kuSecondary)
                        : Text(Image(systemName: "square.fill")).foregroundColor(.white.opacity(0.06)))
                t = Text("\(t)\(part)")
            }
        }
        return t
    }

    private var flowLine: some View {
        FlowLayout(spacing: fontSize * 0.28, lineSpacing: 2) {
            header
            ForEach(ChatFlowToken.tokens(message.segments)) { token in
                switch token {
                case .word(_, let w): Text(w)
                case .emote(_, let base, let overlays):
                    ZStack {
                        EmoteView(name: base.name, url: base.url, provider: base.provider, height: emoteHeight, animate: true)
                        ForEach(overlays, id: \.self) { top in
                            EmoteView(name: top.name, url: top.url, provider: top.provider, height: emoteHeight, animate: true)
                        }
                    }
                }
            }
        }
        .font(.system(size: fontSize))
    }

    private func loadStills() async {
        for seg in message.segments {
            switch seg {
            case .text: continue
            case .emote(_, let url, let provider), .overlay(_, let url, let provider):
                guard images[url] == nil else { continue }
                if let img = await EmoteDataCache.shared.image(for: url, provider: provider) { images[url] = img; failed.remove(url) } else { failed.insert(url) }
            }
        }
    }
}
