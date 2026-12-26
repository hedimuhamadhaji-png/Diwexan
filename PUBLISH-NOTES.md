# Diwexan publish notes

Binary assets (fonts/icons) are stored base64 under ci-assets/ and decoded by the GitHub Actions workflow before building.
Workflow: .github/workflows/android.yml — pasted in by HeDi on 26 December 2026 (Muse lacks workflows permission for future edits; paste the whole file in GitHub if it ever changes).
Signing: permanent keystore secrets (KEYSTORE_*) added 26 December 2026; CI builds --release signed with the permanent key and publishes diwexan-test.apk + .sha256 (first verified signed release test-18). Keystore backup is kept privately by HeDi — never commit it. Gradle wrapper jar stored as ci-assets b64, decoded by workflow and tool/restore.sh.
