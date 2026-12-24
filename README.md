# Diwexan Test — دیوەخان

Kurdish tea-house board games by Hedi Haji.
© 2026 هێدی حاجی • Hedi Haji — هەموو مافەکان پارێزراون

**Status: private test («وەشانی تێست»), not a public launch.**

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

## Signing — read before publishing

Test APKs are debug-signed. Before any public release, create ONE permanent
release keystore, back it up safely, store it in GitHub Secrets
(`KEYSTORE_BASE64`, `KEYSTORE_PASSWORD`, `KEY_ALIAS`, `KEY_PASSWORD`) and
sign release builds with it. Changing the signing key later means users
cannot install updates over the old app.

Build: flutter build apk --debug (or GitHub Actions workflow android.yml)

## Security

- **Exact-link allowlist:** the app only ever loads the one published
  Diwexan page above (plus invite codes). A QR code, config file or web
  page cannot point it at another site — not even another muse.ai page —
  so no fake login page can appear inside the app. External links are
  limited to WhatsApp/Telegram share and this repo's release page;
  everything else is blocked in both Dart and native Android code.
- **Verify the APK:** every release publishes `diwexan-test.apk.sha256`
  next to the APK. Check it before installing:
  `sha256sum -c diwexan-test.apk.sha256`. Only download Diwexan from
  https://github.com/hedimuhamadhaji-png/Diwexan/releases/latest — copies
  from anywhere else are not ours and could contain anything.
- **No secrets in this repo:** no API keys, passwords or signing keys are
  committed (`.gitignore` blocks keystores/`key.properties`/`.env*`); the
  only token used is GitHub Actions' own short-lived `github.token`.
- The app asks for one permission only: INTERNET. No cleartext traffic,
  no Android backup of app data.
