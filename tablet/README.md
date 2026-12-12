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
| Pacchetto | `com.lumenos.screen` |

## Responsabilità

- disegnare tre pagine: Home, griglia widget, luci;
- ricevere lo stato dal backend via WebSocket e mostrarlo;
- mandare al backend solo comandi sulle luci, "aggiorna meteo" e la posizione del brano;
- scaricare e mettere in cache lo sfondo sfocato dal backend;
- restare in kiosk: schermo sempre acceso, modalità immersiva, avvio automatico;
- mostrare con calma quando il backend non risponde.

## Non fa

- non legge e non modifica la configurazione;
- non parla con il telefono;
- non sfoca e non ridimensiona immagini;
- non usa posizione, fotocamera, internet.

## Struttura

```
tablet/
├── assets/
│   ├── fonts/                 Inter (200/300/400), Manrope (200/300), Sora (200/300)
│   └── sfondo/                notte.jpg, alba.jpg, salotto.jpg — 1280 × 800, morbide
├── lib/
│   ├── main.dart              avvio, immersiva, orizzontale, tela 1280 × 800
│   ├── dati_finti.dart        stato di prova e le quattro disposizioni della griglia
│   ├── formati.dart           gradi, min/max, vento, tempi
│   ├── tema/
│   │   ├── misure.dart        griglia, colori, raggi, tipografia, durate, curve
│   │   └── font_corrente.dart carattere scelto nelle impostazioni
│   ├── stato/
│   │   ├── modelli.dart       stato immutabile: meteo, luci, griglia, aspetto, musica
│   │   └── stato.dart         unico punto di lettura e scrittura + orologio
│   ├── salvataggio/
│   │   ├── copia_configurazione.dart  le scelte da e verso JSON, campo per campo
│   │   └── config_locale.dart         canale con Android: leggi e scrivi il file
│   ├── sfondo/sfondo.dart     quattro profili, dissolvenza 600 ms, parallasse
│   ├── vetro/
│   │   ├── vetro.dart         pannello di vetro scuro, normale e opaco
│   │   ├── tocco.dart         pressione a 0.96 per 120 ms
│   │   ├── barra_tocco.dart   barra di luminosità, si tocca un punto
│   │   ├── pulsante_tondo.dart
│   │   ├── pillola.dart       scelta fra opzioni: altezza 48, raggio 24
│   │   └── comparsa.dart      opacità + 8 px, 240 ms, a cascata
│   ├── schermate/
│   │   ├── tabs.dart          pagine in loop, tendine, widget aperto, cassetto delle app
│   │   ├── home.dart          orologio lock-screen e angolino meteo
│   │   ├── griglia.dart       posizioni degli slot e pannelli
│   │   ├── luci.dart          pagina Luci a tutta larghezza
│   │   ├── centro_controllo.dart  tendina dall'alto: stato e comandi rapidi
│   │   ├── impostazioni.dart      tendina dal basso: personalizzazione
│   │   └── widget_espanso.dart    un widget quasi a schermo intero, con la X
│   └── widget/                i widget della griglia, uno per file, più il registro
└── test/widget_test.dart      28 prove: Home, griglia, loop, tendine, widget aperto, luci,
                              impostazioni, nessun abbassamento da solo, salvataggio
```

## Gesti

| Gesto | Effetto |
| --- | --- |
| Scorrimento orizzontale | cambia pagina, in loop nei due sensi |
| Scorrimento verso il basso | apre il centro di controllo |
| Scorrimento verso l'alto | apre le impostazioni |
| Tocco su un widget | lo apre quasi a schermo intero |
| Tocco sulla X | chiude il widget |
| Scorrimento verso il basso con un widget aperto | chiude il widget |

## Personalizzazione

Dal tablet, tendina dal basso: carattere (Inter, Manrope, Sora), disposizione della griglia (Classica, Meteo, Luci, Musica), sfondo, peso e posizione dell'orologio, dimensione dell'orologio, movimento ridotto. Le scelte vivono in memoria: al riavvio l'app torna ai valori di `dati_finti.dart`. Quando il backend c'è, gli stessi valori si salvano in `config.json`.

## Sfondo personalizzabile

Finché il backend non c'è, i profili sono locali: `notte`, `alba`, `salotto` (immagini 1280 × 800 già morbide come i frame del backend) e `gradiente`, disegnato per costruzione. Il cambio usa la stessa dissolvenza di 600 ms che userà il backend.

Per provarli sul tablet: in build di **debug** un tocco sull'orologio della Home passa al profilo seguente. In release il tocco non fa niente: lo sfondo arriverà dal telefono.

## Comandi

```bash
flutter pub get
flutter analyze
flutter test
flutter build apk --release --target-platform android-arm64
adb install -r build/app/outputs/flutter-apk/app-release.apk
adb shell am start -n com.lumenos.screen/.MainActivity
```

Preparazione del tablet, kiosk, launcher e ADB: `../docs/PIATTAFORMA.md`. Misure e regole visive: `../docs/DESIGN.md` e `../docs/STRUTTURA.md`.

## Vincoli tecnici

- `--target-platform android-arm64`: niente APK universale, niente x86.
- Impeller **spento** con meta-data nel manifest: su Android 7 si usa Skia su OpenGL ES.
- `minSdk 24`, `targetSdk 24`. Non alzare il target: Android 7 serve solo a questa app. La regola di Google Play sul target API è disattivata nel `build.gradle.kts` (`ExpiredTargetSdkVersion`).
- `screenOrientation="landscape"`, `keepScreenOn="true"`, filtro `HOME` sull'activity.
- Una sola immagine di sfondo in memoria, 1280 × 800, già morbida dal backend.
- Niente `BackdropFilter`, `ImageFiltered`, `saveLayer`: il vetro è un riempimento con bordo e luce su 40 px.
- Animazioni solo su opacità e trasformazioni; nessun ciclo infinito.
