# Security

## Reporting a vulnerability

Report security issues through GitHub's private vulnerability reporting on this repository (Security > Report a vulnerability).

Include the app version, build number, affected component, impact and a minimal reproduction. Never include live credentials, other people's data, signed stream URLs, account cookies, private keys or provisioning profiles.

If a credential is exposed, revoke or rotate it with its issuer right away. Removing it from source does not erase it from git history, forks or build artifacts.

## Scope

- Neither app has its own servers or accounts. On iPhone and iPad, Kick sign-in runs on kick.com's own page inside the app. Session cookies stay in the on-device WebKit store and go only to Kick. The live viewer token request can send those cookies and the session bearer token to `websockets.kick.com`. On Apple TV, sign-in uses Kick's QR link from your phone. The account token stays in the Apple TV Keychain and goes only to Kick for the viewer token, your profile, follows and chat. Signed out, both apps report live watch time anonymously.
- IPAs ship unsigned so you can sign them with your own certificate or Apple ID.
- There is no supported-version matrix. Fixes ship in the next build.

## CI and publication rules

- Build jobs run with read-only repository access, commit-pinned actions and disabled checkout credential persistence. Workflows use no repository secrets or `pull_request_target`. Failed pull request builds may upload build logs. Only manually started prerelease jobs receive `contents: write` to publish GitHub releases.
- Build scripts fetch the Amazon IVS SDK from AWS's public distribution. They verify its pinned SHA-256 checksum and Apple/Amazon signature. The iPhone and iPad package keeps the SDK's privacy manifest.
- Never commit signing material, IPAs, logs containing stream URLs or a shared OAuth client secret.
