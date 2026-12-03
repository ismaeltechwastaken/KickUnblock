import SwiftUI
import AVKit
import KickUnblockCore

struct TVPlayerScreen: View {
    let request: PlayRequest
    @EnvironmentObject private var model: TVModel
    @StateObject private var playback = TVPlayback()
    @StateObject private var chat = TVChatModel()
    @AppStorage(TVPrefKey.chatOpen) private var chatOpen = TweakDefault.chatOpen
    @State private var showChat: Bool
    @FocusState private var videoFocused: Bool

    init(request: PlayRequest) {
        self.request = request
        let d = UserDefaults.standard
        let open = d.object(forKey: TVPrefKey.chatOpen) == nil ? TweakDefault.chatOpen : d.bool(forKey: TVPrefKey.chatOpen)
        _showChat = State(initialValue: open && request.chat != nil)
    }

    var body: some View {
        ZStack {
            if let failure = playback.failure {
                StatusMessage(systemImage: "exclamationmark.triangle", text: failure) { playback.retry() }
                    .frame(maxHeight: .infinity)
                    .onExitCommand { model.playing = nil }
            } else {
                TVPlayerController(player: playback.player, chatAvailable: request.chat != nil, showChat: showChat,
                                   variants: playback.variants, selectedHeight: playback.selectedHeight,
                                   onToggleChat: toggleChat) { playback.select(height: $0) }
                    .disabled(showChat)
                if showChat {
                    HStack(spacing: 0) {
                        TVVideoLayer(player: playback.player)
                            .overlay {
                                Button(action: toggleChat) { Color.clear }
                                    .buttonStyle(InvisibleButtonStyle())
                                    .focused($videoFocused)
                                    .onAppear { videoFocused = true }
                                    .onPlayPauseCommand { playback.togglePlay() }
                                    .onExitCommand { model.playing = nil }
                            }
                        TVChatPanel(chat: chat, account: model.account)
                            .frame(width: 560)
                            .focusSection()
                    }
                    .onExitCommand { model.playing = nil }
                    .background(Color.black)
                    .transition(.opacity)
                }
            }
        }
        .overlay {
            if playback.failure == nil, playback.resolving || (showChat && playback.waiting) {
                ProgressView()
                    .padding(.trailing, showChat ? 560 : 0)
                    .allowsHitTesting(false)
            }
        }
        .animation(.easeInOut(duration: 0.2), value: showChat)
        .background(Color.black)
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("tv-player")
        .ignoresSafeArea()
        .onChange(of: playback.ended) { if playback.ended { model.playing = nil } }
        .onAppear {
            playback.start(request, presence: model.makePresence())
            if let t = request.chat { chat.start(t, globalEmotes: model.globalEmotes) }
        }
        .onDisappear {
            playback.stop()
            chat.stop()
        }
    }

    private func toggleChat() {
        guard request.chat != nil else { return }
        showChat.toggle()
        chatOpen = showChat
    }
}

struct TVVideoLayer: UIViewRepresentable {
    let player: AVPlayer

    func makeUIView(context: Context) -> PlayerLayerView {
        let v = PlayerLayerView()
        v.playerLayer.videoGravity = .resizeAspect
        v.playerLayer.player = player
        return v
    }

    func updateUIView(_ v: PlayerLayerView, context: Context) {
        if v.playerLayer.player !== player { v.playerLayer.player = player }
    }
}

final class PlayerLayerView: UIView {
    override class var layerClass: AnyClass { AVPlayerLayer.self }
    var playerLayer: AVPlayerLayer { layer as! AVPlayerLayer }
}

struct InvisibleButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label.contentShape(Rectangle())
    }
}

struct TVPlayerController: UIViewControllerRepresentable {
    let player: AVPlayer
    let chatAvailable: Bool
    let showChat: Bool
    let variants: [HLSVariant]
    let selectedHeight: Int?
    let onToggleChat: () -> Void
    let onSelectHeight: (Int?) -> Void

    func makeUIViewController(context: Context) -> AVPlayerViewController {
        let vc = AVPlayerViewController()
        vc.player = player
        vc.allowsPictureInPicturePlayback = false
        vc.transportBarCustomMenuItems = menuItems()
        return vc
    }

    func updateUIViewController(_ vc: AVPlayerViewController, context: Context) {
        if vc.player !== player { vc.player = player }
        vc.transportBarCustomMenuItems = menuItems()
    }

    private func menuItems() -> [UIMenuElement] {
        var items: [UIMenuElement] = []
        if chatAvailable {
            let toggle = onToggleChat
            let open = showChat
            items.append(UIAction(title: open ? "Hide chat" : "Show chat",
                                  image: UIImage(systemName: open ? "bubble.left.and.bubble.right.fill" : "bubble.left.and.bubble.right"),
                                  state: open ? .on : .off) { _ in toggle() })
        }
        if !variants.isEmpty {
            let pick = onSelectHeight
            var choices: [UIMenuElement] = [UIAction(title: "Auto", state: selectedHeight == nil ? .on : .off) { _ in pick(nil) }]
            for v in variants {
                guard let h = v.height else { continue }
                choices.append(UIAction(title: v.label, state: selectedHeight == h ? .on : .off) { _ in pick(h) })
            }
            items.append(UIMenu(title: "Resolution", image: UIImage(systemName: "sparkles.tv"), children: choices))
        }
        return items
    }
}
