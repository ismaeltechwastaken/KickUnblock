# KickUnblock Privacy Policy

## Playback

The Amazon IVS player handles live playback in KickUnblock and sends playback quality data to Amazon. KickUnblock uses Apple's player for live rewind, AirPlay, VODs and clips. KickUnblockTV uses Apple's player for all playback.

Neither app includes Mux, Datazoom, Datadog, Firebase, Fingerprint, advertising SDKs, attribution SDKs or ad-identifier APIs.

## Data stored on your device

KickUnblock stores this data on iPhone and iPad.

| Data | Storage | Removal |
| --- | --- | --- |
| Local followed channels and saved clips/VODs/channels | UserDefaults | Remove the item, use Delete all app data or delete the app |
| Tweaks | UserDefaults | Reset all tweaks or Delete all app data |
| Developer Diagnostics settings and recent emotes | UserDefaults | Delete all app data |
| Blocked chat words and users | UserDefaults | Remove them in Tweaks, use Delete all app data or delete the app |
| OAuth tokens and client settings | iOS Keychain, ThisDeviceOnly | Sign out to remove tokens or use Delete all app data to remove both |
| Emote/image data | Bounded memory caches and app/system URL caches | Delete all app data or system eviction |
| Optional Kick web sign-in | WebKit website data store | Sign out of the web session or use Delete all app data |
| Downloaded VODs | Documents/Downloads, visible in Files | Delete download or app |
| Saved clips | Photos, when saved | Delete it in Photos |
| Opt-in playback event buffer | Memory only | Disable diagnostics or restart the app |

KickUnblockTV stores follows and settings in UserDefaults on your Apple TV. Remove all follows in Settings clears your follows. Delete the app to clear both follows and settings.

KickUnblockTV sign-in is optional. It uses Kick's TV sign-in with a QR code and a code you confirm in the Kick app on your phone. The Kick account token stays in the Apple TV Keychain for this device only. Log Out in Settings removes it.

Kick web sign-in runs on Kick's own page, separate from OAuth. The app checks who you're signed in as with Kick before showing account features.

## Network connections

Both apps fetch content from Kick's website, public APIs, media CDNs and image CDNs. They connect to Pusher for chat, plus 7TV when enabled. KickUnblock also connects to Kick identity services for optional OAuth, plus BTTV and FFZ when enabled. Kick hosts its own login page and web player. If you set an OAuth token endpoint in Tweaks, that server handles token requests. If you set a custom emote URL in Tweaks, Kick emote images load from that URL.

When live chat is open in KickUnblock with 7TV emotes or 7TV badges and name colors enabled, the app connects to 7TV's live update service (events.7tv.io). Both settings are on by default and can be turned off in Tweaks. Emote updates use the broadcaster's 7TV user and emote set IDs. Badge and name color updates use the broadcaster's Kick user ID. The service receives those IDs without your account or identity data. If you set the optional chat relay URL in Tweaks, that server handles chat instead of Pusher and receives the broadcaster's Kick user ID without Kick cookies.

Both apps report live watch time to Kick's viewer service at `websockets.kick.com`. They send the channel ID, plus the livestream ID when available. If you're signed in on Kick's web page in KickUnblock, the viewer token request sends your Kick web session cookies and bearer token to that host. If you're signed in on KickUnblockTV, the viewer token request sends your Kick account token to that host. Both apps report as anonymous viewers when you aren't signed in. The connection runs only during live playback. It stops when you pause or close the player.

When live chat is open on iPhone or iPad, KickUnblock requests settings like slow mode from `mobile.kick.com/api/v1/channels/{channelID}/chat/settings` without using your Kick web session. If you're signed in on Kick's page, the app uses your `kick.com` web session to check your follow and subscription status at `/api/v2/channels/{slug}/me`. It loads emotes your account can use, including Collectibles, from `/emotes/{slug}`. Tapping Follow in chat sends a request to `/api/v2/channels/{slug}/follow`. If Kick asks to finish on kick.com, the note offers an Open in web view button that opens the channel's About page in the same web view. Selecting Reply prepares a draft. Kick receives the reply when you send it.

When you sign in on KickUnblockTV, the app opens a connection to Kick's realtime service through `tv.kick.com` to wait for your phone's approval. It then asks `kick.com/api/tv/link/authenticate/{uuid}` for your account token. The QR code holds a one-time pairing ID and code, nothing else. Signed in, KickUnblockTV sends the token only to Kick, to check who you are at `kick.com/api/v1/user`, import follows from `/api/v2/channels/followed`, send chat messages and request the viewer token above.

Copying a stream URL or opening it in another player shares that playback URL. It can expire and stays out of diagnostic exports. Neither app has servers of its own. Your Kick web session cookies and account token only go to Kick services.

## Privacy questions and reports

Open a repository issue for general privacy questions, with no personal data included. Use the private route in [SECURITY.md](SECURITY.md) for anything sensitive, and check [SUPPORT.md](SUPPORT.md) for what to redact. Never share tokens, cookies, client secrets, signed playback URLs or signing material.
