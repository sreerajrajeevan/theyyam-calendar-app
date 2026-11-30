# Theyyam Calendar — Android app

A native Flutter app for [theyyamcalendar.in](https://www.theyyamcalendar.in).
It reads the **same data files as the website** (`data.csv`, `year_mapping.csv`,
`kavu_slugs.json`) live, so updating the website updates the app. A snapshot of
the data is bundled in `assets/data/` so the app works offline on first launch.

## Features
- Animated splash, home, festival calendar (with Malayalam dates and nakshatram),
  festival details with day-wise schedule timeline, Theyyam / Kavu / Places explorer,
  search, saved items, reminders (local notifications), English / Malayalam / Hindi.
- Original vector Theyyam artwork (`lib/art/`), animated in code — no stock photos.
- Theyyam photos come from the Theyyam Wiki where available (same as the website).
- "Directions" opens Google Maps: the festival's `googlemap_link` if filled in,
  otherwise a search for the kavu name, place and district.

## Build
GitHub Actions (`.github/workflows/build.yml`) builds the APK and a web preview on
every push — download them from the run's **Artifacts**.

Locally: `flutter pub get && flutter run`.

## Publishing as an update to the existing Play Store app
1. Set `applicationId` in `android/app/build.gradle.kts` to the current app's package name.
2. Bump `version:` in `pubspec.yaml` above the current Play Store version code.
3. Sign with the existing upload key: add repository secrets `TC_KEYSTORE_BASE64`
   (base64 of the .jks), `TC_KEYSTORE_PASSWORD`, `TC_KEY_ALIAS`, `TC_KEY_PASSWORD`,
   or create `android/key.properties` locally (git-ignored).
4. For the Play Store, build an app bundle: `flutter build appbundle --release`.
