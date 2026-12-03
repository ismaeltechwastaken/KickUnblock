import SwiftUI
import KickUnblockCore

enum EmoteDrawerTab: Hashable, Identifiable {
    case recents, collectibles, global, channel(String), kick, sevenTV, other

    var id: String {
        switch self {
        case .recents: "Recents"
        case .collectibles: "Collectibles"
        case .global: "Global"
        case .channel(let id): id
        case .kick: "Kick"
        case .sevenTV: "7TV"
        case .other: "Other"
        }
    }
}

struct EmoteDrawer: View {
    @EnvironmentObject var model: AppModel
    @Environment(\.dismiss) private var dismiss
    let slug: String?
    let thirdParty: EmoteIndex
    @Binding var recents: RecentEmotes
    let onPick: (PickerEmote) -> Void
    @State private var tab: EmoteDrawerTab = .global
    @State private var sets: KickEmoteSets?
    @State private var loadFailed = false
    @State private var query = ""
    @State private var retry = 0
    @State private var didChooseInitialTab = false

    private func emotes(_ tab: EmoteDrawerTab) -> [PickerEmote] {
        switch tab {
        case .recents:
            guard let sets else { return recents.items }
            let usable = Set(sets.all.filter { !$0.locked }.compactMap(\.kickID))
            return recents.items.filter { $0.provider != .kick || $0.kickID.map(usable.contains) == true }
        case .collectibles: return sets?.collectibles ?? []
        case .global: return sets?.global ?? []
        case .channel(let id): return sets?.channels.first { $0.id == id }?.emotes ?? []
        case .kick: return sets?.emoji ?? []
        case .sevenTV: return thirdParty.pickerEmotes(provider: .sevenTV)
        case .other:
            return (thirdParty.pickerEmotes(provider: .bttv) + thirdParty.pickerEmotes(provider: .ffz))
                .sorted { $0.name.localizedCaseInsensitiveCompare($1.name) == .orderedAscending }
        }
    }

    private func title(_ tab: EmoteDrawerTab) -> String {
        switch tab {
        case .channel(let id): return sets?.channels.first { $0.id == id }?.title ?? "Channel"
        case .other: return "BTTV·FFZ"
        default: return tab.id
        }
    }

    private var isKickTab: Bool {
        switch tab {
        case .collectibles, .global, .channel, .kick: true
        default: false
        }
    }

    private var items: [PickerEmote] {
        let all = emotes(tab)
        let q = query.trimmingCharacters(in: .whitespacesAndNewlines)
        return q.isEmpty ? all : all.filter { $0.name.localizedCaseInsensitiveContains(q) }
    }

    var body: some View {
        NavigationStack {
            VStack(spacing: 10) {
                ScrollViewReader { proxy in
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 6) {
                            ForEach(visibleTabs) { option in
                                Button {
                                    tab = option
                                    query = ""
                                } label: {
                                    Text(title(option)).font(.subheadline.weight(.semibold))
                                        .lineLimit(1)
                                        .padding(.horizontal, 14)
                                        .frame(minHeight: 44)
                                        .contentShape(Rectangle())
                                        .foregroundStyle(tab == option ? ThemeReader().onAccent : Color.kuPrimary)
                                        .background(tab == option ? ThemeReader().accent : ThemeReader().surface,
                                                    in: RoundedRectangle(cornerRadius: 8))
                                }
                                .buttonStyle(.plain)
                                .id(option)
                                .accessibilityIdentifier("emote-tab-\(option.id)")
                                .accessibilityAddTraits(tab == option ? .isSelected : [])
                            }
                        }
                    }
                    .onChange(of: tab) { _, t in withAnimation { proxy.scrollTo(t, anchor: .center) } }
                }
                TextField("Search emotes", text: $query)
                    .textFieldStyle(.roundedBorder).autocorrectionDisabled().textInputAutocapitalization(.never)
                    .accessibilityIdentifier("emote-search")
                ScrollView {
                    if items.isEmpty {
                        VStack(spacing: 12) {
                            Text(emptyText).font(.footnote).foregroundStyle(.kuSecondary)
                            if loadFailed && isKickTab {
                                Button("Retry") { retry += 1 }
                            }
                        }.padding(.top, 30)
                    } else {
                        LazyVGrid(columns: [GridItem(.adaptive(minimum: 44), spacing: 8)], spacing: 8) {
                            ForEach(items) { emote in
                                Button { onPick(emote) } label: { EmoteTile(emote: emote) }
                                    .buttonStyle(.plain)
                                    .disabled(emote.locked)
                                    .accessibilityLabel(emote.locked ? "\(emote.name), subscribers only" : emote.name)
                                    .accessibilityIdentifier("emote-item-\(emote.id)")
                            }
                        }
                    }
                }
                .scrollDismissesKeyboard(.interactively)
            }
            .padding()
            .background(ThemeReader().background.ignoresSafeArea())
            .navigationTitle("Emotes")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) { Button("Done") { dismiss() } }
            }
        }
        .themedControlTint()
        .preferredColorScheme(.dark)
        .onAppear {
            guard !didChooseInitialTab else { return }
            didChooseInitialTab = true
            tab = recents.items.isEmpty ? .global : .recents
        }
        .onChange(of: visibleTabs) { _, tabs in if !tabs.contains(tab) { tab = .global } }
        .task(id: "\(slug ?? ""):\(retry):\(model.webSession.identity?.id ?? 0)") {
            sets = nil
            loadFailed = false
            guard let slug, !slug.isEmpty else { loadFailed = true; return }
            do {
                let loaded = try await model.emoteSets(slug: slug)
                guard !Task.isCancelled else { return }
                sets = loaded
            } catch {
                guard !Task.isCancelled else { return }
                loadFailed = true
            }
        }
    }

    private var visibleTabs: [EmoteDrawerTab] {
        var tabs: [EmoteDrawerTab] = [.recents]
        if !(sets?.collectibles.isEmpty ?? true) { tabs.append(.collectibles) }
        tabs.append(.global)
        tabs += (sets?.channels ?? []).map { .channel($0.id) }
        tabs += [.kick, .sevenTV]
        if !thirdParty.pickerEmotes(provider: .bttv).isEmpty || !thirdParty.pickerEmotes(provider: .ffz).isEmpty { tabs.append(.other) }
        return tabs
    }

    private var emptyText: String {
        if !query.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty { return "No matching emotes." }
        switch tab {
        case .recents: return "You haven't used any emotes yet"
        case .collectibles, .global, .channel, .kick:
            if loadFailed { return "Couldn't load Kick emotes." }
            if sets == nil { return "Loading…" }
            return "No emotes here yet."
        case .sevenTV: return "No 7TV emotes loaded for this channel."
        case .other: return "No BTTV or FFZ emotes loaded."
        }
    }
}

struct EmoteTile: View {
    let emote: PickerEmote
    var size: CGFloat = 44
    var body: some View {
        ZStack {
            if let url = emote.displayURL {
                EmoteView(name: emote.name, url: url, provider: emote.provider, height: Double(size) * 0.7, animate: false)
                    .allowsHitTesting(false)
            } else {
                Text(emote.name).font(.caption2).lineLimit(1)
            }
        }
        .frame(width: size, height: size)
        .contentShape(Rectangle())
        .clipped()
        .background(Color.white.opacity(0.06), in: RoundedRectangle(cornerRadius: 8))
        .overlay(alignment: .bottomTrailing) {
            if emote.locked { Image(systemName: "lock.fill").font(.system(size: 10)).padding(3) }
        }
        .opacity(emote.locked ? 0.45 : 1)
    }
}
