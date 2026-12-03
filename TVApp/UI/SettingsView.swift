import SwiftUI
import KickUnblockCore

struct SettingsView: View {
    @EnvironmentObject private var model: TVModel
    @AppStorage(PrefKey.hideMature) private var hideMature = TweakDefault.hideMature
    @AppStorage(TVPrefKey.chatOpen) private var chatOpen = TweakDefault.chatOpen
    @AppStorage(PrefKey.emotes7TV) private var sevenTV = TweakDefault.emotes7TV
    @AppStorage(PrefKey.animateEmotes) private var animateEmotes = TweakDefault.animateEmotes
    @AppStorage(TVPrefKey.chatFontSize) private var fontSize = TweakDefault.chatFontSize
    @State private var confirmClear = false
    @State private var showSignIn = false
    @ObservedObject private var account: TVAccount

    init(account: TVAccount) { self.account = account }
    private static let sizes: [(name: String, value: Double)] = [("Small", 22), ("Medium", 26), ("Large", 32)]

    private var version: String {
        let i = Bundle.main.infoDictionary
        return "\(i?["CFBundleShortVersionString"] as? String ?? "1.0") (\(i?["CFBundleVersion"] as? String ?? "0"))"
    }

    var body: some View {
        HStack(alignment: .top, spacing: 80) {
            VStack(spacing: 30) {
                KickUnblockLogoView(size: 260)
                Text("KickUnblockTV").font(.title2.weight(.bold))
                Text("Version \(version)").foregroundStyle(.kuSecondary)
            }
            .frame(width: 520)
            .padding(.top, 60)
            List {
                Section("Account") {
                    if let me = account.identity {
                        Text("You're currently signed in as: \(me.displayName)").foregroundStyle(.kuSecondary)
                        Button("Import follows from Kick") { Task { await model.importFollows() } }
                        if let status = model.importStatus { Text(status).foregroundStyle(.kuSecondary) }
                        Button("Log Out") { account.signOut(); model.resetImportStatus() }
                    } else if account.restoring {
                        Text("Checking your Kick account…").foregroundStyle(.kuSecondary)
                    } else {
                        Text("Sign in to use your Kick account for watch time, follows and chat.").foregroundStyle(.kuSecondary)
                        Button("Sign in") { showSignIn = true }
                    }
                }
                Section("Browsing") {
                    Toggle("Hide mature streams", isOn: $hideMature)
                }
                Section("Chat") {
                    Toggle("Show chat when a stream opens", isOn: $chatOpen)
                    Toggle("7TV emotes", isOn: $sevenTV)
                    Toggle("Animate emotes", isOn: $animateEmotes)
                    Menu {
                        Picker("Text size", selection: $fontSize) {
                            ForEach(Self.sizes, id: \.value) { Text($0.name).tag($0.value) }
                        }
                    } label: {
                        HStack {
                            Text("Text size")
                            Spacer()
                            Text(Self.sizes.first { $0.value == fontSize }?.name ?? "Custom").foregroundStyle(.secondary)
                        }
                    }
                }
                Section("Follows") {
                    Text("\(model.follows.count) followed \(model.follows.count == 1 ? "channel" : "channels"). Follows stay on this Apple TV.").foregroundStyle(.kuSecondary)
                    Button("Remove all follows") { confirmClear = true }
                        .disabled(model.follows.isEmpty)
                }
                Section("About") {
                    Text("KickUnblockTV is not affiliated with Kick.").foregroundStyle(.kuSecondary)
                }
            }
        }
        .onChange(of: sevenTV) { Task { await model.reloadGlobalEmotes() } }
        .task { await account.refreshIdentity() }
        .fullScreenCover(isPresented: $showSignIn) { SignInView(account: account) }
        .confirmationDialog("Remove all follows?", isPresented: $confirmClear) {
            Button("Remove all", role: .destructive) { model.clearFollows() }
        }
    }
}
