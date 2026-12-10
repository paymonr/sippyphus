#!/usr/bin/env bash
# Builds a signed release APK and publishes it as a GitHub Release.
# Usage: tool/release.sh "Release notes text"
# The version comes from pubspec.yaml (version: X.Y.Z+N). Needs android/key.properties.
set -euo pipefail
cd "$(dirname "$0")/.."

notes="${1:?Usage: tool/release.sh \"release notes\"}"
version=$(sed -n 's/^version: \([0-9]*\.[0-9]*\.[0-9]*\)+.*/\1/p' pubspec.yaml)
[ -n "$version" ] || { echo "Could not read version from pubspec.yaml" >&2; exit 1; }
[ -f android/key.properties ] || { echo "android/key.properties missing: release builds must be signed with the release key" >&2; exit 1; }
git diff --quiet && git diff --cached --quiet || { echo "Commit your changes first" >&2; exit 1; }
gh release view "v$version" >/dev/null 2>&1 && { echo "v$version already released" >&2; exit 1; }

flutter test
flutter build apk --release --target-platform android-arm,android-arm64
apk="build/sippyphus-v$version.apk"
cp build/app/outputs/flutter-apk/app-release.apk "$apk"
sha=$(sha256sum "$apk" | cut -d' ' -f1)

git tag -a "v$version" -m "Sippyphus $version"
git push origin "v$version"
gh release create "v$version" "$apk" --title "Sippyphus $version" \
  --notes "$(printf '%s\n\nsha256: %s\n' "$notes" "$sha")"
echo "Released v$version ($sha)"
