#!/usr/bin/env bash
# Builds signed release bundles of both Kingfisher apps (phone and TV) for upload in Play Console.
# Stops before the release build if the brand check finds user-visible "Silo".
#
# Usage: scripts/kingfisher-release.sh <version>
#        <version> is OS.major.minor zero padded, e.g. 27.01.001.
#
# Needs keystore.properties and kingfisher-upload.jks (and google-services.json for push) in the
# iCloud Drive keys folder (Keys/Kingfisher; KINGFISHER_KEYS_DIR overrides it). None is in git.
# The bundles and R8 mappings are copied to build/kingfisher-release/.
set -euo pipefail
cd "$(dirname "$0")/.."

VERSION="${1:-}"
if [[ $# -ne 1 || ! "$VERSION" =~ ^[0-9]{2}\.[0-9]{2}\.[0-9]{3}$ ]]; then
  echo "Usage: $0 <version>   (version like 27.01.001)" >&2
  exit 1
fi

IFS=. read -r OS_PART MAJOR_PART MINOR_PART <<< "$VERSION"
BASE_CODE=$((10#$OS_PART * 100000 + 10#$MAJOR_PART * 1000 + 10#$MINOR_PART))
BUILD_NUMBER=$((10#$MINOR_PART))
if (( BUILD_NUMBER < 1 )); then
  echo "The last segment of the version must be 001 to 999." >&2
  exit 1
fi
PHONE_CODE=$((BASE_CODE * 2))
TV_CODE=$((BASE_CODE * 2 + 1))

KEYS_DIR="${KINGFISHER_KEYS_DIR:-$HOME/Library/Mobile Documents/com~apple~CloudDocs/Keys/Kingfisher}"
PROPERTIES="$KEYS_DIR/keystore.properties"
[[ -f "$PROPERTIES" ]] || { echo "keystore.properties is missing from $KEYS_DIR; Play needs a signed bundle." >&2; exit 1; }

property() {
  local line
  line="$(grep -E "^[[:space:]]*$1[[:space:]]*=" "$PROPERTIES" | head -n 1 || true)"
  line="${line#*=}"
  line="${line#"${line%%[![:space:]]*}"}"
  printf '%s' "${line%"${line##*[![:space:]]}"}"
}

STORE_FILE="$(property storeFile)"
for key in storeFile keyAlias storePassword keyPassword; do
  [[ -n "$(property "$key")" ]] || { echo "$key is missing from $PROPERTIES." >&2; exit 1; }
done
[[ "$STORE_FILE" = /* ]] || STORE_FILE="$KEYS_DIR/$STORE_FILE"
[[ -f "$STORE_FILE" ]] || { echo "Keystore not found at $STORE_FILE." >&2; exit 1; }

export SILO_RELEASE_KEYSTORE="$STORE_FILE"
export SILO_RELEASE_KEYSTORE_PASSWORD="$(property storePassword)"
export SILO_RELEASE_KEY_ALIAS="$(property keyAlias)"
export SILO_RELEASE_KEY_PASSWORD="$(property keyPassword)"

if [[ -z "${JAVA_HOME:-}" ]]; then
  export JAVA_HOME="/opt/homebrew/opt/openjdk@21/libexec/openjdk.jdk/Contents/Home"
fi
if [[ -z "${ANDROID_HOME:-}" ]]; then
  export ANDROID_HOME="$HOME/Library/Android/sdk"
fi

if [[ -f "$KEYS_DIR/google-services.json" ]]; then
  cp "$KEYS_DIR/google-services.json" androidApp/google-services.json
else
  echo "Warning: no google-services.json in $KEYS_DIR; this build has no push notifications." >&2
fi

./gradlew :androidApp:assembleDebug :androidTvApp:assembleDebug
scripts/kingfisher-brand-check.sh

PHONE_AAB="androidApp/build/outputs/bundle/release/androidApp-release.aab"
TV_AAB="androidTvApp/build/outputs/bundle/release/androidTvApp-release.aab"
rm -f "$PHONE_AAB" "$TV_AAB"

./gradlew -Dorg.gradle.jvmargs="-Xmx4g -Dfile.encoding=UTF-8" \
  :androidApp:bundleRelease :androidTvApp:bundleRelease \
  -PsiloVersionName="$VERSION" \
  -PsiloBuildNumber="$BUILD_NUMBER" \
  -PsiloVersionCode="$BASE_CODE" \
  -PsiloReleaseChannel=release

for bundle in "$PHONE_AAB" "$TV_AAB"; do
  [[ -f "$bundle" ]] || { echo "Build finished without $bundle." >&2; exit 1; }
done

OUT="build/kingfisher-release"
mkdir -p "$OUT"
cp "$PHONE_AAB" "$OUT/Kingfisher-$VERSION-phone.aab"
cp "$TV_AAB" "$OUT/Kingfisher-$VERSION-tv.aab"
[[ ! -f androidApp/build/outputs/mapping/release/mapping.txt ]] || cp androidApp/build/outputs/mapping/release/mapping.txt "$OUT/Kingfisher-$VERSION-phone-mapping.txt"
[[ ! -f androidTvApp/build/outputs/mapping/release/mapping.txt ]] || cp androidTvApp/build/outputs/mapping/release/mapping.txt "$OUT/Kingfisher-$VERSION-tv-mapping.txt"

echo "Built $VERSION:"
echo "  $PHONE_AAB (versionCode $PHONE_CODE)"
echo "  $TV_AAB (versionCode $TV_CODE)"
echo "Copies for Play Console in $OUT:"
ls -1 "$OUT" | sed 's/^/  /'
