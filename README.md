<p align="center">
  <picture>
    <source media="(prefers-color-scheme: light)" srcset="Resources/brand/lockup-light.svg">
    <img src="Resources/brand/lockup-dark.svg" alt="KickUnblock" width="420">
  </picture>
</p>

<p align="center">
  Ad-free Kick for iPhone, iPad and Apple TV. Fast native SwiftUI apps for live streams, VODs and chat.
</p>

<p align="center">
  <img src="https://img.shields.io/badge/iOS-17%2B-75FD45?style=flat-square&labelColor=0B0B0B" alt="iOS 17+">
  <img src="https://img.shields.io/badge/tvOS-26%2B-75FD45?style=flat-square&labelColor=0B0B0B" alt="tvOS 26+">
  <img src="https://img.shields.io/badge/KickUnblock-1.0_(1)-75FD45?style=flat-square&labelColor=0B0B0B" alt="KickUnblock 1.0 (1)">
  <img src="https://img.shields.io/badge/KickUnblockTV-1.0_(0)-75FD45?style=flat-square&labelColor=0B0B0B" alt="KickUnblockTV 1.0 (0)">
  <img src="https://img.shields.io/badge/license-MIT-75FD45?style=flat-square&labelColor=0B0B0B" alt="MIT license">
  <img src="https://img.shields.io/badge/SwiftUI-native-75FD45?style=flat-square&labelColor=0B0B0B" alt="SwiftUI">
  <a href="https://discord.gg/gNgrNhrQYU"><img src="https://img.shields.io/badge/Discord-join-75FD45?style=flat-square&labelColor=0B0B0B&logo=discord&logoColor=white" alt="Join the Discord"></a>
</p>

---

KickUnblock is an open-source, ad-free Kick viewer for iPhone and iPad. KickUnblockTV brings the same stripped-down viewer to Apple TV. Neither app has its own servers or accounts, so you can watch without signing in. Follows and saved clips stay on your device.

On iPhone and iPad, live streams normally use the Amazon IVS player Kick used up to version 40.34. VODs and clips use Apple's player. On Apple TV, Apple's player handles live streams and VODs.

## Install

Add the **IsmaelTech's iPAs** source to your signer app. You can also download the latest KickUnblock IPA from [Releases](../../releases) and sign it with your own certificate.

<p align="center">
  <a href="https://repo.ismaeltech.dev/add.html?app=altstore"><img src="https://img.shields.io/badge/Add_to-AltStore-75FD45?style=for-the-badge&labelColor=0B0B0B" alt="Add to AltStore"></a>
  <a href="https://repo.ismaeltech.dev/add.html?app=sidestore"><img src="https://img.shields.io/badge/Add_to-SideStore-75FD45?style=for-the-badge&labelColor=0B0B0B" alt="Add to SideStore"></a>
  <a href="https://repo.ismaeltech.dev/add.html?app=feather"><img src="https://img.shields.io/badge/Add_to-Feather-75FD45?style=for-the-badge&labelColor=0B0B0B" alt="Add to Feather"></a>
  <a href="https://repo.ismaeltech.dev/add.html?app=ryuksign"><img src="https://img.shields.io/badge/Add_to-RyukSign-75FD45?style=for-the-badge&labelColor=0B0B0B" alt="Add to RyukSign"></a>
  <a href="https://repo.ismaeltech.dev/add.html?app=flarestore"><img src="https://img.shields.io/badge/Add_to-FlareStore-75FD45?style=for-the-badge&labelColor=0B0B0B" alt="Add to FlareStore"></a>
</p>

You can also add the source URL manually.

```text
https://repo.ismaeltech.dev/repo.json
```

For Apple TV, download the latest KickUnblockTV IPA from [Releases](../../releases) and sideload it with [Sideloadly](https://sideloadly.io) or [atvloadly](https://github.com/bitxeno/atvloadly).

## KickUnblock

<p align="center">
  <img src="Resources/screenshots/ios-browse.jpg" alt="Browse on iPhone" width="24%">
  <img src="Resources/screenshots/ios-player.jpg" alt="Live stream with chat on iPhone" width="24%">
  <img src="Resources/screenshots/ios-tweaks.jpg" alt="Tweaks on iPhone" width="24%">
</p>

- Takes about 6.9 MB installed, compared to 145 MB for Kick's iPhone app (40.35.7).
- Strips out 35.2 MB of ad and analytics frameworks from Kick's app. No MediaTailorSDK (7.77 MB), ProgrammaticAccessLibrary (15.8 MB), OMSDK_Amazon2 (380 KB), DzMediaTailorAdapter (212 KB), DzBase (9.90 MB), MuxCore (536 KB) or MUXSDKStats (597 KB).
- Watch live streams up to 1080p60 without signing in, skipping the roughly 50-second HD trial limit on Kick's website.
- Rewind live streams to the start when Kick records them. Jump back with Go to LIVE.
- Picture in Picture, background audio, AirPlay and a mini player for browsing.
- Sleep timer for streams, VODs and clips.
- Download VODs to Files and save clips to Photos.
- 7TV emotes in chat with overlay emotes drawn on top. Optional BTTV and FFZ support.
- Live 7TV emote updates as you watch.
- 7TV badges and name colors enabled by default.
- Long-press a live chat message to pick Reply. In followers-only chat, follow the channel on Kick straight from chat when signed in with your Kick web session. If Kick asks to finish on kick.com, Open in web view takes you there inside the app.
- Chat mode chips appear in order for slow mode, followers only, subscribers only and emotes only. Kick enforces slow mode.
- Rejected messages show a short Error note with the reason, then clear on their own.
- The emote picker groups Recents, Global, each available channel, Kick and 7TV. Signed-in crate emotes appear under Collectibles, with BTTV·FFZ added when available.
- Chat emotes show a placeholder until they load. If one fails, chat shows its name.
- Block words or people right from chat.
- Chat history loads on join without duplicate messages.
- Chat replay plays along with VODs.
- Fullscreen chat as a column, overlay or hidden.
- Animated emotes pause in Low Power Mode or when your phone gets hot.
- Hide mature streams, bot commands, repeated messages and sub alerts.
- Local follows, including imports from Kick, stay on your device with your saved clips.
- Sign in on kick.com's own page to chat and track Drops progress.
- Reports live watch time to Kick. Sign in on Kick's page inside the app so watch time counts toward crates, Drops and level badges.
- Carbon and Pure Black themes with accent colors. Includes seven app icons.
- Tweaks for chat size, quality, skip length, opening screen and more.

## KickUnblockTV

<p align="center">
  <img src="Resources/screenshots/tv-browse.jpg" alt="Browse on Apple TV" width="32%">
  <img src="Resources/screenshots/tv-player.jpg" alt="Live stream with chat on Apple TV" width="32%">
  <img src="Resources/screenshots/tv-settings.jpg" alt="Settings on Apple TV" width="32%">
</p>

- Strips out 2.51 MB of analytics and tracking frameworks from Kick's TV app. No FirebaseAnalytics (39.8 KB), GoogleAppMeasurement (39.8 KB), GoogleAppMeasurementIdentitySupport (40.0 KB), MuxCore (1.51 MB) or FingerprintPro (884 KB). Also drops the Datadog, Firebase and Mux stats built into Kick's TV app code.
- Takes about 3 MB installed, compared to 73 MB for Kick's TV app (1.4.3).
- Home screen with your live followed channels, top streams and top categories.
- Followed channels refresh when you return to Home or Following.
- Browse categories and search channels with exact names first.
- View recent broadcasts and follow right from the channel page.
- Live streams and VODs play in Apple's player. Includes a resolution picker, subtitles and audio tracks.
- Live streams run about 5 seconds behind real time in my tests (4.1 to 4.6 seconds at 1080p, down from about 16 seconds).
- When a stream ends, the player closes and returns you. If a stream stalls or drops, KickUnblockTV checks the channel and tries to reconnect. If recovery fails, it shows a Try again screen.
- Watch live streams up to 1080p60 without signing in, skipping the roughly 50-second HD trial limit on Kick's website.
- Sign in with a QR code. Scan it with your phone and confirm the code in the Kick app.
- Signed in, your watch time counts toward crates, Drops and level badges. Signed out, it reports as an anonymous viewer.
- Import your Kick follows to your Apple TV.
- Toggle chat beside the stream from the player, complete with Kick and 7TV emotes, Kick badges and name colors.
- Send chat messages from your Apple TV when signed in. Join the Chat also opens chat on your phone with a QR code.
- Adjust chat text size in Settings.
- Follows stay on your Apple TV.
- Hide mature streams.

## Known issues

- The Amazon IVS player sends playback quality data to Amazon.

## Repository layout

```text
App/            SwiftUI app: player, chat, browsing, account, tweaks
TVApp/          KickUnblockTV, the Apple TV app
Sources/        KickUnblockCore, the platform-neutral Swift package (models, parsing, policy)
Config/         Info.plists and privacy manifest
Resources/      Brand assets, app icon sources and screenshots
Scripts/        Build, packaging and SDK fetch helpers
.github/        IPA build workflows and issue templates
project.yml     XcodeGen project definition
build-mac.sh    Unsigned KickUnblock IPA build
build-tv.sh     Unsigned KickUnblockTV IPA build
```

## Releases

Public testing started at **1.0 (0)** with tag `v1.0-build0`. The iPhone and iPad prerelease **KickUnblock 1.0 (1)** uses tag `kickunblock-b1`. Tester fixes bump the build number to 2, 3 and onward, keeping the version at 1.0.

KickUnblockTV starts at **1.0 (0)** with tag `kickunblocktv-b0` and tracks its own build number.

## Build it yourself

Requires macOS, Swift and Python 3. Install Xcode with the iOS and tvOS SDKs.

```bash
bash build-mac.sh
bash build-tv.sh
```

Both scripts fetch the pinned Amazon IVS SDK and XcodeGen. `build-mac.sh` builds a Release iOS IPA into `build/unsigned/release/`. `build-tv.sh` builds a Release Apple TV IPA into `build/unsigned-tv/release/`. Both output unsigned, verified IPAs.

## Credits

Inspired by [TwitchUnblock](https://github.com/MXFia19/TwitchUnblock) by MXFia19. KickUnblock is written from scratch for Kick with no copied code.

Live playback on iPhone and iPad uses the public [Amazon IVS Player SDK](https://docs.aws.amazon.com/ivs/latest/LowLatencyUserGuide/player.html). The wordmark uses Space Grotesk (SIL Open Font License 1.1).

## Disclaimer

KickUnblock and KickUnblockTV are not affiliated with Kick in any way.

## License

Project code is [MIT](LICENSE). Third-party SDKs keep their own licenses. Kick is a trademark of its owner.
