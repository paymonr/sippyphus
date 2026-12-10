#!/usr/bin/env bash
# Builds a signed release APK and publishes it as a GitHub Release.
# Usage: tool/release.sh "Release notes text"
# The version comes from pubspec.yaml (version: X.Y.Z+N). Needs android/key.properties.
# Safe to re-run after a failure: it reuses the tag and replaces a leftover draft.
set -euo pipefail
cd "$(dirname "$0")/.."

notes="${1:?Usage: tool/release.sh \"release notes\"}"
version=$(sed -n 's/^version: \([0-9]*\.[0-9]*\.[0-9]*\)+.*/\1/p' pubspec.yaml)
[ -n "$version" ] || { echo "Could not read version from pubspec.yaml" >&2; exit 1; }
[ -f android/key.properties ] || { echo "android/key.properties missing: release builds must be signed with the release key" >&2; exit 1; }
git diff --quiet && git diff --cached --quiet || { echo "Commit your changes first" >&2; exit 1; }
tag="v$version"
# A tag left by an earlier failed run is reused, but only if it is this commit.
if git rev-parse -q --verify "refs/tags/$tag" >/dev/null; then
  [ "$(git rev-parse "$tag^{commit}")" = "$(git rev-parse HEAD)" ] ||
    { echo "$tag already exists on another commit" >&2; exit 1; }
fi
# A draft is what an earlier failed run left behind: replace it.
if draft=$(gh release view "$tag" --json isDraft -q .isDraft 2>/dev/null); then
  [ "$draft" = true ] || { echo "$tag already released" >&2; exit 1; }
  gh release delete "$tag" --yes
fi

flutter test
flutter build apk --release --target-platform android-arm,android-arm64
apk="build/sippyphus-v$version.apk"
cp build/app/outputs/flutter-apk/app-release.apk "$apk"
sha=$(sha256sum "$apk" | cut -d' ' -f1)

git rev-parse -q --verify "refs/tags/$tag" >/dev/null || git tag -a "$tag" -m "Sippyphus $version"
git push origin "$tag"
# Created as a draft so the app never sees a release whose APK upload failed;
# published only once the upload has finished.
gh release create "$tag" "$apk" --draft --verify-tag --title "Sippyphus $version" \
  --notes "$(printf '%s\n\nsha256: %s\n' "$notes" "$sha")"
gh release edit "$tag" --draft=false
echo "Released $tag ($sha)"
