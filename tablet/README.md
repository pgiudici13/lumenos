# `tablet/` — lo schermo

App Flutter Android per il tablet ASUS P00C. Mostra solo l'interfaccia. Non ha impostazioni, non calcola niente, non parla con Hue.

## Macchina di destinazione (misurata via ADB)

| Voce | Valore |
| --- | --- |
| Modello | ASUS P00C (ZenPad 8"), seriale `G6NPCV0169543SZ` |
| Android | 7.0, API 24 |
| ABI | `arm64-v8a` |
| Schermo | 1280 × 800 px, 160 dpi, 1 dp = 1 px, 59,99 Hz |
| RAM | 2 GB |
| Rete | Wi-Fi `CrystalNet`, IP `192.168.99.191` |
| Collegamento | cavo USB al PC, sempre alimentato |

## Responsabilità

- disegnare le tre schermate: Home, Luci, Musica;
- ricevere lo stato dalla Pi via WebSocket e mostrarlo;
- mandare alla Pi solo comandi sulle luci e "aggiorna meteo";
- scaricare e mettere in cache lo sfondo sfocato dalla Pi;
- restare in kiosk: schermo sempre acceso, modalità immersiva, avvio automatico;
- mostrare con calma quando la Pi non risponde.

## Non fa

- non legge e non modifica la configurazione;
- non parla con il telefono;
- non sfoca e non ridimensiona immagini;
- non usa posizione, fotocamera (tranne il lettore QR una volta), internet.

## Struttura prevista (tappa 2)

```
tablet/
├── pubspec.yaml
├── android/app/src/main/AndroidManifest.xml   # filtro HOME + BOOT_COMPLETED
├── lib/
│   ├── main.dart
│   ├── stato/                # client WebSocket, cache stato, coda comandi
│   ├── schermate/home.dart
│   ├── schermate/luci.dart
│   ├── schermate/musica.dart
│   └── vetro/                # pannello di vetro, pulsante tondo, barra
└── test/
```

## Vincoli tecnici

- `--target-platform android-arm64`: niente APK universale, niente x86.
- Impeller **disattivato** con meta-data nel manifest: su Android 7 si usa Skia su OpenGL ES.
- `minSdkVersion 24`, `targetSdkVersion 24`. Non alzare il target: Android 7 serve solo a questa app.
- `android:screenOrientation="landscape"`, `android:keepScreenOn="true"`.
- Una sola immagine di sfondo in memoria, 1280 × 800, già sfocata dalla Pi.

## Comandi

```bash
flutter pub get
flutter build apk --release --target-platform android-arm64
adb install -r build/app/outputs/flutter-apk/app-release.apk
adb shell am start -n com.lumenos.screen/.MainActivity
```

Preparazione del tablet, kiosk, launcher e ADB: `../docs/PIATTAFORMA.md`.
