# Diwexan Test — دیوەخان

Kurdish tea-house board games by Hedi Haji.
© 2026 هێدی حاجی • Hedi Haji — هەموو مافەکان پارێزراون

**Status: private test («وەشانی تاقیکاری»), not a public launch.**

The Android app is a full-screen shell around the published Diwexan website,
so the app and the website are exactly the same game. Online multiplayer,
friends, private rooms by code/QR, block/report and rematch **are connected**
and work through the website. Real ads and real payments are **not**
connected: cups, rewarded ads and cup packs are simulated test mode only,
clearly labelled, and no real money is taken.

Games: Dominoes, Backgammon (2-player), Okey (Kurdistan-city rules) and
Ludo. Klawên (کڵاوکڵاوێن) is shown as «بەم زوانە دێت» (coming soon).
Kurdish/Arabic/English, 50-cup stakes, gifts and table themes.

Play: https://muse.ai/s/diwexan-pl7rixrfcxdxy7/noAeWk6tzfaXHXHbqzt_17zzK28Qc0WLijB-T67RHew
APK: https://github.com/hedimuhamadhaji-png/Diwexan/releases/latest
Package: com.hedihaji.diwexan

Deep links: `diwexan://join?code=XXXX` opens the app at that table;
invite/QR links to the game site also offer the app when installed.

Site URL config, honestly: launch loads the built-in/cached URL at
once and refreshes `app-config.json` in the background for the next
launch. The exact-link allowlist pins scheme/host/path, so the config
can only ever supply the SAME published page (query/fragment variant)
— it cannot move the app to a new published page; that needs a new APK.

## Signing — read before publishing

The build is wired for ONE permanent release keystore; until it exists,
APKs are debug-signed **test only** and must not be the public release.
Changing the signing key later means users cannot install updates over
the old app, so do this once and back the key up:

1. Create the keystore (keep the file and passwords somewhere safe,
   never commit them — `.gitignore` blocks `*.jks`/`key.properties`):
   `keytool -genkeypair -v -keystore diwexan-release.jks -alias diwexan -keyalg RSA -keysize 2048 -validity 10000`
2. In GitHub repo Settings → Secrets and variables → Actions, add:
   `KEYSTORE_BASE64` (output of `base64 -w0 diwexan-release.jks`),
   `KEYSTORE_PASSWORD`, `KEY_ALIAS` (`diwexan`), `KEY_PASSWORD`.
3. The checked-in workflow `.github/workflows/android.yml` decodes the
   keystore from the secrets to a temp file and
   `android/app/build.gradle.kts` signs `--release` with it
   (locally, `android/key.properties` with `storeFile`, `storePassword`,
   `keyAlias`, `keyPassword` does the same). **Fail closed:** without
   the full keystore configuration a release build now FAILS (Gradle
   guard in `android/app/build.gradle.kts`, plus a secret-presence
   check in the updated workflow kept at `docs/android-workflow.yml`)
   instead of silently publishing a debug-signed APK. Only an explicit
   local `ALLOW_DEBUG_RELEASE_SIGNING=true` opt-in allows a debug-signed
   test build; CI never sets it.

**Current state (26 December 2026):** the workflow is pasted in, the
four `KEYSTORE_*` secrets are added, and CI runs analyze + tests,
builds `--release` signed with the permanent key, and publishes the
APK with its `.sha256` (first verified signed release: test-18,
certificate CN=Hedi Haji). Releases up to test-15 were debug-signed
test builds without checksums; do not distribute those.
Round-6 + round-7 workflow updates (concurrency guard,
`gh release create --target` pinning the tag to the built commit, a
CI check that the docs paste copy matches the live workflow, and a
versionCode floor so a recreated workflow cannot reset versionCode
below Play's last upload) are in `docs/android-workflow.yml`
awaiting HeDi's paste over `.github/workflows/android.yml` —
verified 29 December 2026 that the live GitHub workflow is still
the older version. See PUBLISH-NOTES.md.

Build locally: `sh tool/restore.sh` once after cloning (restores the
Gradle wrapper jar, icons and fonts stored as base64 under
`ci-assets/`, because the push tooling for this repo is UTF-8 only),
then `flutter build apk --release`.

## Security

- **Exact-link allowlist:** the app only ever loads the one published
  Diwexan page above (plus invite codes). A QR code, config file or web
  page cannot point it at another site — not even another muse.ai page —
  so no fake login page can appear inside the app. External links are
  limited to WhatsApp/Telegram share and this repo's release page;
  everything else is blocked in both Dart and native Android code.
- **Verify the APK:** the workflow publishes `diwexan-test.apk.sha256`
  next to the APK; check it before installing:
  `sha256sum -c diwexan-test.apk.sha256`. Only download
  Diwexan from
  https://github.com/hedimuhamadhaji-png/Diwexan/releases/latest — copies
  from anywhere else are not ours and could contain anything.
- **No secrets in this repo:** no API keys, passwords or signing keys are
  committed (`.gitignore` blocks keystores/`key.properties`/`.env*`); the
  only token used is GitHub Actions' own short-lived `github.token`.
- Permissions: INTERNET plus ACCESS_NETWORK_STATE (normal permission,
  no prompt; used only to auto-retry when the connection returns).
  No cleartext traffic, no Android backup of app data. The WebView
  gets no file access, no geolocation and no mixed content; note
  `onNavigationRequest` allowlists main-frame navigation only, so
  subresources of the one allowed page itself are not separately
  allowlisted.
- **JavaScript sign-off (explicit, Devin round 7):** the WebView runs
  unrestricted JavaScript because the game website needs it. There
  is **no JavaScript bridge** (`JavascriptChannel`) in the app, so
  page JS cannot reach native code, files or intents; the accepted
  residual risk is an XSS on the one allowed page running inside
  the WebView. Media playback does not require a user gesture so
  opponent-move game sounds can play; both decisions are documented
  at the call sites in `lib/main.dart`. Pinch-zoom is enabled for
  accessibility.
- `material_ui` is Flutter's official Material library
  (github.com/flutter/packages), successor to the deprecated
  `package:flutter/material.dart`; it is pinned exactly in pubspec.


> Signing: permanent release keystore secrets added 26 December 2026; CI release builds are signed with the permanent key and publish a .sha256 checksum.
