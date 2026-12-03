# Changelog

## KickUnblockTV 1.0 (0)

First public prerelease of KickUnblockTV for Apple TV (tvOS 26 and later).

- Leaves out all analytics and tracking frameworks from Kick's TV app.
- Home screen with live followed channels, top streams and top categories.
- Followed channels refresh when you return to Home or Following.
- Browse categories, search channels and open channel pages with recent broadcasts.
- Live streams and VODs in Apple's player with a resolution picker.
- Watch live streams up to 1080p60 without signing in, skipping the roughly 50-second HD trial limit on Kick's website.
- Live streams run about 5 seconds behind real time in my tests.
- Closes the player and returns you when a stream ends.
- Checks the channel and tries to reconnect if a stream stalls or drops. Shows a Try again screen if recovery fails.
- Sign in with a QR code and your phone.
- Signed-in watch time counts toward crates, Drops and level badges. Signed out, it reports as an anonymous viewer.
- Import your Kick follows to your Apple TV.
- Chat beside the stream with Kick and 7TV emotes, Kick badges and name colors.
- Send chat messages from your Apple TV when signed in, or scan Join the Chat to chat on your phone.
- Local follows on Apple TV and an option to hide mature streams.

## 1.0 (1)

- VODs play again after Kick moved their playback links. If a VOD still has no link, the app says so instead of showing a black screen.
- Rewinding a live stream to the start works again with Kick's new recording links.
- Opening the app no longer stops music or podcasts from other apps. Audio switches over only when a stream starts, and your music can pick up again after you close the player.
- Picked emotes insert by name in the message box and post as emotes.
- Kick emotes render as images in live chat, chat history and replay.
- Recent and global emotes preload before you open the emote picker.
- Clearer host, sub and gift messages in chat.
- Rejected messages show a short Error note with the reason, then clear on their own.
- Chat mode chips appear in order for slow mode, followers only, subscribers only and emotes only. Settings come from `mobile.kick.com`, with slow mode enforced by Kick.
- Follow a channel on Kick from followers-only chat when signed in with your Kick web session. If Kick asks to finish on kick.com, the note includes an Open in web view button for the channel's About page.
- Long-press a chat message and pick Reply to answer it.
- Emote picker organizes Recents, Global, each available channel, Kick and 7TV. Crate emotes appear under Collectibles when signed in, with BTTV·FFZ shown when available.
- Chat emotes show a placeholder until they load. If one fails, chat shows its name.
- Installed app size drops to about 6.9 MB, down from 13.7 MB.
- Reports live watch time to Kick. Sign in on Kick's page inside the app so watch time counts toward crates, Drops and level badges.

### Known issues

- The Amazon IVS player sends playback quality data to Amazon.

## 1.0 (0)

First public prerelease for testing and bug reports.

- Leaves out the ad and analytics frameworks from Kick's app.
- Rewind live streams to the start and jump back to live.
- Picture in Picture, background audio, AirPlay and a mini player.
- Sleep timer, VOD downloads to Files and saved clips in Photos.
- 7TV emotes, live emote updates, badges and name colors. Optional BTTV and FFZ support.
- Duplicate-free chat history and VOD chat replay.
- Block words or people from chat. Hide mature streams, bot commands, repeated messages and sub alerts.
- Local follows, including imports from Kick, stay on your device with saved clips.
- Sign in on kick.com's own page to chat and track Drops progress.
- Carbon and Pure Black themes with accent colors. Includes seven app icons.
- Tweaks for chat size, quality, skip length and opening screen.

### Known issues

- Plays live streams without reporting watch time to Kick for crates, Drops or level badges.
- The Amazon IVS player sends playback quality data to Amazon.
