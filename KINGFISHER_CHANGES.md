# Kingfisher fork changes

Kingfisher is LanteaCorp's fork of Silo (`upstream` = Silo-Server/silo-android). This file lists every upstream file the fork modifies, replaces or adds, so merges from upstream stay easy. Built on Silo.

Regenerate the list of touched files:

    git diff --stat upstream/main -- . ':!KINGFISHER_CHANGES.md'
    git status --porcelain

Rule: update this file in the same change as any edit to an upstream file.

## Code and behaviour changes

- `androidApp/build.gradle.kts`, `androidTvApp/build.gradle.kts`: `applicationId` `org.siloserver.silo` -> `com.lanteacorp.kingfisher` (both apps share one id, one store listing). Namespaces unchanged.
  After a merge, check: `grep -n 'applicationId' androidApp/build.gradle.kts androidTvApp/build.gradle.kts`. Re-check if upstream touched `defaultConfig` or versionCode logic.
- `androidApp/src/androidMain/AndroidManifest.xml`: `<application android:label>` `@string/app_name` -> `"Kingfisher"` (literal, so the untranslated/generated string catalog is not touched).
  Check: `grep -n 'android:label' androidApp/src/androidMain/AndroidManifest.xml`.
- `androidTvApp/src/androidMain/AndroidManifest.xml`: `android:label` `@string/app_name` -> `"Kingfisher"` on `<application>` and on the main activity (2 places).
  Check: `grep -n 'android:label' androidTvApp/src/androidMain/AndroidManifest.xml`. New activities upstream may add `@string/app_name` labels; replace them too.
- `androidApp/src/androidMain/kotlin/org/siloserver/silo/android/ui/screens/auth/AuthComponents.kt` (`SiloLogo`): drawable `R.drawable.silo_wordmark` -> `R.drawable.kingfisher_lockup` (added file, see below); `contentDescription` "Silo" -> "Kingfisher".
  Check: `grep -n 'kingfisher_lockup\|Kingfisher' <file>`. Re-check if upstream changed `SiloLogo`.
- `androidTvApp/.../ui/screens/servers/TvChangeAccountScreen.kt`: wordmark `contentDescription` "Silo" -> "Kingfisher" (drawable name `silo_wordmark` kept; the file content is replaced).
  Check: `grep -n 'contentDescription = "Kingfisher"' <file>`.
- `androidTvApp/.../ui/screens/settings/TvSettingsScreen.kt`: fallback account name `"Silo"` -> `"Kingfisher"`; version label `"Silo ${clientVersionLabel(...)}"` -> `"Kingfisher ${...}"`.
  Check: `grep -n 'Kingfisher' <file>` (expect 2 hits).
- `androidApp/.../res/values/colors.xml`, `androidTvApp/.../res/values/colors.xml`: `silo_icon_background` `#FF010D9F` -> `#FF101D2B` (Kingfisher navy; adaptive icon background).
  Check: `grep -rn silo_icon_background androidApp androidTvApp --include=colors.xml`.
- `androidTvApp/.../androidUnitTest/.../ui/theme/TvLauncherIconAssetsTest.kt`: updated to the new icon art. Removed the "centre pixel transparent" assertion (the mark is no longer a hollow shape); opaque-bounds ranges changed to x 122..137 / 310..325, y 133..149 / 282..298, width 180..198, height 142..158; "mark pixel" detector changed from red-dominant to near-white (r,g,b > 230); near-white ceiling for the square icon `/50` -> `/10`.
  Check: run `TvLauncherIconAssetsTest` after regenerating assets; if upstream edited the test, merge by hand and keep the ranges matching the generated icons.
- TV vector drawables `androidTvApp/.../res/drawable/silo_mark.xml`, `silo_wordmark.xml`: content replaced with Kingfisher mark / wordmark paths (generated, see assets). Resource names unchanged.

## Branding text changes

- `NOTICE` in `android-shared/src/androidMain/res/`, `androidApp/src/androidMain/res/`, `androidTvApp/src/androidMain/res/` (identical edits): brand notice now names Kingfisher / "LanteaCorp, a Lantea LLC company", adds a "Built on Silo" attribution section, and states remaining Silo assets stay Silo Media L.L.C. property under `TRADEMARK.md`.
  Check: `grep -c 'Built on Silo' */src/androidMain/res/NOTICE android-shared/src/androidMain/res/NOTICE`. On upstream conflict keep our text.

## Brand assets replaced in place

Same filename, format and pixel size; generated from `kingfisher-resources/Images/Scripts/generate_assets.py` (startup splash: `generate_splash.py`, same folder) in the workspace sibling `kingfisher-resources`. Never hand-edited. After a merge that touches or adds brand images, re-run the generators.

- `androidApp/src/androidMain/res/mipmap-{hdpi,mdpi,xhdpi,xxhdpi,xxxhdpi}/ic_launcher.png`, `ic_launcher_foreground.png`
- `androidTvApp/src/androidMain/res/mipmap-{hdpi,mdpi,xhdpi,xxhdpi,xxxhdpi}/ic_launcher.png`, `ic_launcher_foreground.png`
- `androidApp/src/androidMain/res/drawable/silo_wordmark.png`
- `androidTvApp/src/androidMain/res/drawable/tv_banner.png`
- `android-shared/src/androidMain/res/drawable-nodpi/silo_project_icon.png`
- `android-shared/src/androidMain/res/raw/startup_splash.mp4`, `startup_splash_hd.mp4`
- `assets/icon.png`

(The TV vector drawables `silo_mark.xml` / `silo_wordmark.xml` are generated the same way; listed above.)

## Files added by the fork

- `androidApp/src/androidMain/res/drawable/kingfisher_lockup.png` (untracked; generated; used by `AuthComponents.kt`)
- `KINGFISHER_CHANGES.md` (this file)

## Deliberately NOT changed

Do not "fix" these; they are internal identifiers or upstream-owned.

- Gradle root project name; namespaces `org.siloserver.silo.android` / `org.siloserver.silo.tv`; Kotlin package names; type and symbol names (`SiloApplication`, `SiloLogo`, `Theme.Silo`).
- `silo://` deep-link scheme; OIDC callback scheme `org.siloserver.silo:/auth/callback` (`NativeSignIn.kt`); mDNS service types; debug broadcast actions (`org.siloserver.silo.debug.*`).
- `SILO_*` env vars and `silo*` Gradle properties.
- Resource names such as `silo_wordmark`, `silo_mark`, `silo_project_icon`, `silo_blue*`.
- Translated `values-xx` strings, and the generated default string catalog `strings_catalog.xml`.
- Upstream `LICENSE`, `PLATFORM-EXCEPTION.md`, `TRADEMARK.md`, `THIRD_PARTY_NOTICES.md`, `AGENTS.md`/`CLAUDE.md`.
- Push: no topic change needed (FCM has no topic pin). Push needs only `androidApp/google-services.json` for the Kingfisher Firebase project; it is gitignored and not in the repo.

## Known still-upstream, pending a decision

Verified by grep; not fixed.

- `fastlane/Appfile` (`package_name("org.siloserver.silo")`) and `fastlane/Fastfile` (`PACKAGE_NAME = "org.siloserver.silo"`).
- Baseline-profile generators: `PACKAGE_NAME = "org.siloserver.silo"` in `baselineprofile/.../BaselineProfileGenerator.kt` and `baselineprofile-tv/.../TvBaselineProfileGenerator.kt`.
- `scripts/android-playback-test.sh` (`APP_ID`, receiver component) and `scripts/build-push-shield.sh` (`APP_ID`) use `org.siloserver.silo`.
- Hosted diagnostics: `DEFAULT_HOSTED_DIAGNOSTICS_BASE_URL` points at `diagnostics.siloserver.org` (`shared/.../network/api/HostedDiagnosticsApi.kt`); `appId` default `"org.siloserver.silo"` in `android-shared/.../diagnostics/HostedDiagnostics.kt`.
- Privacy link `siloserver.org/privacy`: `SettingsScreen.kt` (phone) and `TvDiagnosticsComponents.kt` (TV); no third copy found by grep.
- `app_name` is still "Silo" in `android-shared/src/androidMain/res/values/strings_catalog.xml` (the manifest labels bypass it).
- Download folder name `"Silo"` in `android-shared/.../downloads/DownloadStorage.kt`; LAN discovery fallback server name `"Silo"` in `LanServerDiscovery.kt`.
- No in-app licence / source-code link (AGPL notice) yet.
