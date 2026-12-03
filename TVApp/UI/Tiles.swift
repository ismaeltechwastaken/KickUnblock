import SwiftUI
import KickUnblockCore

struct StreamTile: View {
    let stream: TVStream
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            RemoteImage(url: stream.thumbnailURL)
                .aspectRatio(16 / 9, contentMode: .fill)
                .overlay(alignment: .topLeading) { LiveBadge(viewers: stream.viewers).padding(14) }
                .overlay(alignment: .topTrailing) {
                    if stream.isMature {
                        Text("18+").font(.caption2.weight(.bold)).padding(.horizontal, 10).padding(.vertical, 4)
                            .background(.red.opacity(0.85), in: RoundedRectangle(cornerRadius: 6)).padding(14)
                    }
                }
        }
        .buttonStyle(.card)
        .accessibilityLabel([stream.channelName, stream.title, stream.category, stream.viewers.map { "\(DisplayFormat.compactCount($0)) watching" }]
            .compactMap { $0 }.filter { !$0.isEmpty }.joined(separator: ", "))
        .overlay(alignment: .bottom) {
            HStack(alignment: .top, spacing: 16) {
                Avatar(url: stream.avatarURL, size: 52)
                VStack(alignment: .leading, spacing: 4) {
                    Text(stream.title.isEmpty ? stream.channelName : stream.title).font(.callout.weight(.semibold)).lineLimit(1)
                    Text([stream.channelName, stream.category].compactMap { $0 }.joined(separator: " · "))
                        .font(.caption).foregroundStyle(.kuSecondary).lineLimit(1)
                }
                Spacer(minLength: 0)
            }
            .alignmentGuide(.bottom) { $0[.top] - 18 }
        }
        .padding(.bottom, 90)
    }
}

struct CategoryTile: View {
    let category: TVCategory

    var body: some View {
        NavigationLink(value: CategoryRoute(category: category)) {
            RemoteImage(url: category.imageURL, placeholder: "square.grid.2x2")
                .aspectRatio(3 / 4, contentMode: .fill)
        }
        .buttonStyle(.card)
        .accessibilityLabel([category.name, category.viewers.map { "\(DisplayFormat.compactCount($0)) watching" }].compactMap { $0 }.joined(separator: ", "))
        .overlay(alignment: .bottom) {
            VStack(spacing: 2) {
                Text(category.name).font(.caption.weight(.semibold)).lineLimit(1)
                if let v = category.viewers {
                    Text("\(DisplayFormat.compactCount(v)) watching").font(.caption2).foregroundStyle(.kuSecondary)
                }
            }
            .alignmentGuide(.bottom) { $0[.top] - 16 }
        }
        .padding(.bottom, 70)
    }
}

struct VideoTile: View {
    let video: VODItem
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            RemoteImage(url: video.thumbnailURL)
                .aspectRatio(16 / 9, contentMode: .fill)
                .overlay(alignment: .bottomTrailing) {
                    if let d = video.duration {
                        Text(TVFormat.clock(d)).font(.caption2.weight(.semibold)).monospacedDigit()
                            .padding(.horizontal, 10).padding(.vertical, 4)
                            .background(.black.opacity(0.75), in: RoundedRectangle(cornerRadius: 6)).padding(14)
                    }
                }
        }
        .buttonStyle(.card)
        .accessibilityLabel([video.title, video.duration.map { TVFormat.clock($0) }].compactMap { $0 }.joined(separator: ", "))
        .overlay(alignment: .bottom) {
            VStack(alignment: .leading, spacing: 4) {
                Text(video.title).font(.caption.weight(.semibold)).lineLimit(1)
                Text([video.views.map { "\(DisplayFormat.compactCount($0)) views" }, video.startedAt.map { $0.formatted(.relative(presentation: .named)) }]
                    .compactMap { $0 }.joined(separator: " · "))
                    .font(.caption2).foregroundStyle(.kuSecondary)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .alignmentGuide(.bottom) { $0[.top] - 16 }
        }
        .padding(.bottom, 80)
    }
}
