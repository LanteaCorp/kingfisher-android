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

- Privacy policy link: `https://siloserver.org/privacy` -> `https://kingfisherserver.com/privacy` in `androidApp/.../ui/screens/settings/SettingsScreen.kt` (`SILO_PRIVACY_POLICY_URL`) and `androidTvApp/.../ui/screens/settings/diagnostics/TvDiagnosticsComponents.kt` (`PRIVACY_POLICY_URL`). Why: the app must show our policy, not upstream's.
  Check: `grep -rn 'siloserver.org/privacy' androidApp/src androidTvApp/src android-shared/src shared/src` is empty.
  Next merge (test-merged 19 Dec 2026 against upstream `ee5370fbe`): upstream moves both links to one constant, `SettingsAcknowledgements.PRIVACY_POLICY_URL` in `android-shared/.../common/ui/settings/TheatreGlassTokens.kt`. `SettingsScreen.kt` will conflict: take upstream's side and change the URL in `TheatreGlassTokens.kt` instead. The same file gains `SOURCE_CODE_URL` pointing at `Silo-Server/silo-android`; point it at `LanteaCorp/kingfisher-android` (the brand check flags it).

- Diagnostics are off (owner decision: no reports to the upstream collector or to the user's own server). One flag, `DIAGNOSTICS_ENABLED = false`, a top-level `const val` in `android-shared/.../common/diagnostics/DiagnosticsStartup.kt`. Where it is read:
  - `DiagnosticsStartup.kt`: `installCrashCapture(context)` and `startCoordinator(provider)` return success without doing anything, so crash capture is not installed and the coordinator is not started.
  - `DiagnosticsModule.kt`: the `DiagnosticsCoordinator` binding returns `InertDiagnosticsCoordinator` (added file, same folder) first, so the real coordinator, identity resolvers, uploader and both diagnostics APIs are never constructed. Its state is the default `DiagnosticsUiState` (`profileEligible = false`, no prompt, no pending reports), which hides the settings entry on phone and TV and every consent prompt.
  - `DiagnosticsUploadWorker.kt`, `HostedDiagnosticsDeletionWorker.kt`: `doWork()` returns success at once, so work already queued by an older build sends nothing.
  - `shared/.../network/api/HostedDiagnosticsApi.kt`: `DEFAULT_HOSTED_DIAGNOSTICS_BASE_URL` `https://diagnostics.siloserver.org` -> `https://diagnostics.invalid`, so the upstream host is not in the APK and could not be reached even if a guard were bypassed.
  Check after a merge: `grep -rn 'DIAGNOSTICS_ENABLED' android-shared/src` (expect the const, 2 in `DiagnosticsStartup.kt`, 1 each in the module and both workers), `grep -rn 'diagnostics.siloserver.org' shared/src android-shared/src androidApp/src androidTvApp/src` is empty, and `InertDiagnosticsCoordinator` still implements every member of `DiagnosticsCoordinator` (the build fails if upstream adds one). Upstream diagnostics unit tests construct their own objects and do not read the flag, so they are expected to pass; `DiagnosticsStartupRobolectricTest` uses the `internal` overloads.
  Still upstream, harmless: `appId` default `"org.siloserver.silo"` in `HostedDiagnostics.kt`.

## Build-time product-name swap

User-visible "Silo" in the string catalogs becomes "Kingfisher" at build time; the upstream `strings_catalog.xml` files (default + 38 locales, generated upstream) are never edited, and tests keep reading the untouched source.

- `kingfisher-branding.gradle` (added, fork-owned, Groovy because a Kotlin script plugin cannot see the AGP types): registers the cacheable task `:android-shared:brandStringCatalogs`. It rewrites every `src/androidMain/res/values*/strings_catalog.xml` into `android-shared/build/generated/kingfisher/res/` (replacing `Silo` with `Kingfisher` in the text of `<string>` and `<item>` only, never in `name=` or comments) and registers that directory per variant with the AGP Variant API (`sources.res.addGeneratedSourceDirectory`). The generated directory overrides the static one, so no duplicate-resource error and no source-set change.
- `android-shared/build.gradle.kts`: one added line before `android {`, `apply(from = "../kingfisher-branding.gradle")`. This is the only upstream line touched for the swap.
- Exclusion lists at the top of `kingfisher-branding.gradle`: `keepResourceNames` (`profiles_farm_silo`, the grain-silo farm icon label) and `keepPhrases` ("Built on Silo", "fork of Silo", "based on Silo", "Silo Media", "upstream Silo", "Silo project"). "Silo Sync" and "Silo Diagnostics" are swapped too (decided 19 Dec 2026), though upstream still hosts those services. `brandName` is defined once.
- Check after every merge: build, then run `scripts/kingfisher-brand-check.sh` (added, fork-owned). It dumps string resources of the built universal APKs with `aapt2` and fails on any remaining "Silo" outside the exclusions (pseudo-locales skipped), and greps Kotlin main sources for string literals containing the word Silo outside a small allowlist (headers, user-agents, download folder, device names). Add a deliberate new case to `KEEP_LITERALS` in the script.

## Hand-edited Kotlin text ("Silo" -> "Kingfisher")

Check for all: `scripts/kingfisher-brand-check.sh` (Kotlin literal part); each file also `grep -n Kingfisher <file>`.

- `android-shared/.../common/profiles/ProfileLaunchPreferences.kt`: 3 `describe` strings.
- `android-shared/.../common/discovery/LanServerDiscovery.kt`: fallback server name `"Kingfisher"`.
- `androidApp/.../ui/screens/cast/SiloCastMiniBar.kt`: `SILO_TV_NAME = "Kingfisher TV"`.
- `androidApp/.../ui/screens/player/MobileVideoPlaybackStarter.kt`: `SERVER_UPGRADE_MEDIA3` message.
- `androidTvApp/.../ui/screens/player/TvPlayerViewModel.kt`: `RECOVERY_UNSUPPORTED`, `SEEK_UNSUPPORTED`, `SERVER_UPGRADE_MEDIA3`.
- `androidTvApp/.../cast/RemotePlaybackIdentityManager.kt`: 2 error messages.
- `androidTvApp/.../cast/TvSiloCastReceiver.kt`: 5 cast error messages.
- `shared/.../model/ebook/EbookVersionSelection.kt`: 2 reason strings. `shared/.../model/server/ServerContract.kt`: 1 message.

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

## Release build

Fork-owned, no upstream file touched. Upstream's fastlane lanes and `.github/workflows/release.yml` stay as they are and are not used (they target `org.siloserver.silo` and need Ruby, fastlane and CI secrets). Upload to Google Play is manual in Play Console.

- `scripts/kingfisher-release.sh <version>`: reads `keystore.properties` from the keys folder and exports the `SILO_RELEASE_*` signing env vars (upstream gradle reads signing only from them), defaults `JAVA_HOME` (JDK 21) and `ANDROID_HOME`, copies `google-services.json` to `androidApp/google-services.json` when present (gitignored; warns that push is off otherwise), builds fresh debug APKs and runs `scripts/kingfisher-brand-check.sh` on them (a failure stops the release), then runs `:androidApp:bundleRelease :androidTvApp:bundleRelease` with the `-Psilo*` version properties. It prints both versionCodes and copies the bundles and R8 mappings to `build/kingfisher-release/Kingfisher-<version>-{phone,tv}.aab` and `-{phone,tv}-mapping.txt`.
- Keys folder: `~/Library/Mobile Documents/com~apple~CloudDocs/Keys/Kingfisher` (`KINGFISHER_KEYS_DIR` overrides). Expected files: `keystore.properties`, `kingfisher-upload.jks`, `google-services.json`. None is in git.
- Version scheme `OS.major.minor` zero padded, e.g. `27.01.001`: `versionName` is that string, base versionCode is the digits without dots (`2701001`), phone = base * 2, TV = base * 2 + 1, `siloBuildNumber` is the last segment (1..999).

## Files added by the fork

- `androidApp/src/androidMain/res/drawable/kingfisher_lockup.png` (untracked; generated; used by `AuthComponents.kt`)
- `android-shared/src/androidMain/kotlin/org/siloserver/silo/common/diagnostics/InertDiagnosticsCoordinator.kt` (see the diagnostics entry)
- `kingfisher-branding.gradle`, `scripts/kingfisher-brand-check.sh` (see the name-swap section)
- `scripts/kingfisher-release.sh` (see the release section)
- `KINGFISHER_CHANGES.md` (this file)

## Deliberately NOT changed

Do not "fix" these; they are internal identifiers or upstream-owned.

- Gradle root project name; namespaces `org.siloserver.silo.android` / `org.siloserver.silo.tv`; Kotlin package names; type and symbol names (`SiloApplication`, `SiloLogo`, `Theme.Silo`).
- `silo://` deep-link scheme; OIDC callback scheme `org.siloserver.silo:/auth/callback` (`NativeSignIn.kt`); mDNS service types; debug broadcast actions (`org.siloserver.silo.debug.*`).
- `SILO_*` env vars and `silo*` Gradle properties.
- Resource names such as `silo_wordmark`, `silo_mark`, `silo_project_icon`, `silo_blue*`.
- The source `strings_catalog.xml` files (default and `values-xx`): never edited, the build rewrites them. Device client names "Silo Android" / "Silo Android TV" in `AndroidDeviceMetadataProvider.kt` stay: the server's `telemetry.ClientLabel` matches `silo android` / `silo android tv` for metrics.
- Upstream `LICENSE`, `PLATFORM-EXCEPTION.md`, `TRADEMARK.md`, `THIRD_PARTY_NOTICES.md`, `AGENTS.md`/`CLAUDE.md`.
- Push: no topic change needed (FCM has no topic pin). Push needs only `androidApp/google-services.json` for the Kingfisher Firebase project; it is gitignored and not in the repo.

## Known still-upstream, pending a decision

Verified by grep; not fixed.

- `fastlane/Appfile` (`package_name("org.siloserver.silo")`) and `fastlane/Fastfile` (`PACKAGE_NAME = "org.siloserver.silo"`).
- Baseline-profile generators: `PACKAGE_NAME = "org.siloserver.silo"` in `baselineprofile/.../BaselineProfileGenerator.kt` and `baselineprofile-tv/.../TvBaselineProfileGenerator.kt`.
- `scripts/android-playback-test.sh` (`APP_ID`, receiver component) and `scripts/build-push-shield.sh` (`APP_ID`) use `org.siloserver.silo`.
- Download folder name `"Silo"` in `android-shared/.../downloads/DownloadStorage.kt`. The on-disk path `Silo/` (also `res/xml/file_paths.xml`) is a pending user decision.
- No in-app licence / source-code link (AGPL notice) yet.
