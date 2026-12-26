#!/bin/sh
# Restore binary files that live in the repo as base64 under ci-assets/
# (the GitHub connector used to push this repo is UTF-8 only, so the
# Gradle wrapper jar, launcher icons and fonts are stored as .b64).
# Run once after cloning, then ./android/gradlew and flutter build work:
#
#   sh tool/restore.sh
#
# CI runs the same decode step automatically. Idempotent.
set -eu
cd "$(dirname "$0")/.."
if [ -d ci-assets ]; then
  find ci-assets -name '*.b64' | while read -r f; do
    out="${f#ci-assets/}"
    out="${out%.b64}"
    mkdir -p "$(dirname "$out")"
    base64 -d "$f" > "$out"
    echo "restored $out"
  done
else
  echo "no ci-assets/ directory (binaries already in place?)"
fi
chmod +x android/gradlew 2>/dev/null || true
if [ -f android/gradle/wrapper/gradle-wrapper.jar ]; then
  echo "gradle wrapper jar present: ./android/gradlew is ready"
else
  echo "WARNING: android/gradle/wrapper/gradle-wrapper.jar still missing" >&2
  exit 1
fi
