# Diwexan publish notes

Binary assets (fonts/icons) are stored base64 under ci-assets/ and decoded by the GitHub Actions workflow before building.
Workflow: .github/workflows/android.yml — if Muse cannot push it (workflows permission), paste the whole file in GitHub.
25 Dec 2026 DeepWiki/Devin fixes: prepared workflow adds keystore-from-secrets signing (debug fallback until HeDi adds secrets) + sha256; HeDi must paste .github/workflows/android.yml whole file (Muse lacks workflows permission) and add KEYSTORE_* secrets per README Signing. Gradle wrapper jar stored as ci-assets b64, decoded by workflow.
