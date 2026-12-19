#!/usr/bin/env bash
# Run after a build: fails if user-visible "Silo" slipped into built APKs or Kotlin string literals.
set -euo pipefail
cd "$(dirname "$0")/.."

KEEP_PHRASES='Built on Silo|fork of Silo|based on Silo|Silo Media|upstream Silo|Silo project'
KEEP_KEYS='profiles_farm_silo'
KEEP_LITERALS='X-Silo-|Silo-Android|Silo-Local-Route|Silo-Probe-Group|Silo Android|/Silo/|"Silo",$|siloserver\.org|silo://|Silo media artwork|restart|Silo provides Jellyfin-compatible'

fail=0
sdk="${ANDROID_HOME:-${ANDROID_SDK_ROOT:-$HOME/Library/Android/sdk}}"
aapt2="$(ls -d "$sdk"/build-tools/*/aapt2 2>/dev/null | sort -V | tail -1)"
[ -x "$aapt2" ] || { echo "aapt2 not found under $sdk/build-tools"; exit 2; }

apks=$(ls androidApp/build/outputs/apk/*/*universal*.apk androidTvApp/build/outputs/apk/*/*universal*.apk 2>/dev/null || true)
[ -n "$apks" ] || { echo "no built APKs; run assembleDebug first"; exit 2; }

for apk in $apks; do
  hits=$("$aapt2" dump resources "$apk" | awk '
    /^ *resource .* string\// { key=$NF; sub(".*string/","",key); next }
    /^ *\((en-rXA|ar-rXB)\) / { next }
    /^ *\(.*\) "/ && key != "" { v=$0; sub(/^ *\([^)]*\) /,"",v); print key "\t" v }' |
    grep -vE "^($KEEP_KEYS)\t" | sed -E "s/($KEEP_PHRASES)//g" | grep -E '\tSilo|[^\t]*\t.*Silo' || true)
  if [ -n "$hits" ]; then
    echo "FAIL $apk: user-visible Silo in string resources:"; echo "$hits" | head -40; fail=1
  else
    echo "ok   $apk"
  fi
done

lits=$(grep -rnE --include='*.kt' '"[^"]*\<Silo\>[^"]*"' \
  android-shared/src/androidMain androidApp/src/androidMain androidTvApp/src/androidMain \
  shared/src/commonMain shared/src/androidMain 2>/dev/null |
  grep -vE "$KEEP_LITERALS" | sed -E "s/($KEEP_PHRASES)//g" | grep '\<Silo\>' |
  grep -vE '^[^:]+:[0-9]+:\s*(//|\*|/\*)' || true)
if [ -n "$lits" ]; then
  echo "FAIL Kotlin literals containing Silo:"; echo "$lits"; fail=1
else
  echo "ok   Kotlin literals"
fi
exit $fail
