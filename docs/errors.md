# Errors and Issues - Tappa 2 Prototype

## Status
Prototype complete and running on Chrome desktop AND installed on ASUS tablet via ADB. Android debug build works after fixing license acceptance.

## Android Debug Build Success
The key fix was: `rm -rf .gradle && /opt/homebrew/bin/sdkmanager --licenses`. This accepted all SDK licenses and allowed:
- `flutter build apk --debug --target-platform android-arm64` ✓
- `flutter run -d all` launching on ASUS P00C tablet ✓

## Completed Work (tablet/ schermate/)

- **home.dart**: Fixed class name to `DatiFints`, added `mainAxisSize: MainAxisSize.max`, removed `SystemBrightness` calls
- **luci.dart**: Fixed `_luminositaGruppo` initialization to `DatiFints.luminositaSchermo.toDouble()`, uses fake data
- **tabs.dart**: Fixed `scrollDelta` access (`notifica.scrollDelta ?? 0.0` instead of `?.dx`), uses fake data
- **dati_finti.dart**: Class `DatiFinti` with fake data (ora, data, luogo, temperatura, min, max, vento, condizione, luminositaSchermo, etc.)
- **flutter analyze**: Clean (only info warnings about deprecated members)

## Android Build Fix
Persistent `LicenceNotAcceptedException` for `ndk;28.2.13676358` resolved by:
1. `rm -rf .gradle` to clean Gradle cache
2. `/opt/homebrew/bin/sdkmanager --licenses` to accept all SDK licenses
3. Build then downloaded SDK Platform 36 and Build-Tools 36 successfully

## Delivered Prototype
- App runs on Chrome desktop at `http://127.0.0.1:.../web_entrypoint.dart`
- App installed and running on ASUS P00C tablet (Android 7.0, API 24, 1280×800)
- Three screens: Home, Luci, griglia with horizontal scroll
- Fake local data (`DatiFints`) working correctly on all screens
- No `BackdropFilter`/`ImageFiltered`/`saveLayer` used
- `flutter analyze` clean

## Device
- ASUS P00C detected via adb: `G6NPCV0169543SZ`
- Android 7.0 (API 24)