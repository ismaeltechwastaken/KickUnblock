import SwiftUI
import KickUnblockCore

@main
struct KickUnblockTVApp: App {
    @StateObject private var model = TVModel()

    var body: some Scene {
        WindowGroup {
            TVRootView()
                .environmentObject(model)
                .preferredColorScheme(.dark)
                .task { await model.reloadGlobalEmotes() }
        }
    }
}

enum TweakDefault {
    static let emotesKick = true
    static let emotes7TV = true
    static let animateEmotes = true
    static let hideMature = false
    static let chatOpen = true
    static let chatFontSize = 26.0
}

enum TVPrefKey {
    static let chatOpen = "kickunblock.tv.chatOpen"
    static let chatFontSize = "kickunblock.tv.chatFontSize"
    static let quality = "kickunblock.tv.quality"
}
