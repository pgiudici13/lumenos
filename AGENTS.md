# AGENTS.md

Guida per chi lavora su LumenOS. Vale per agenti e per persone. Leggi questo file prima di toccare il codice.

## Cos'è LumenOS

Dashboard da camera in tre pezzi. Ogni pezzo ha la sua cartella:

| Cartella | Cosa è | Dove gira |
| --- | --- | --- |
| `pi/` | servizio Dart senza interfaccia: stato, Hue, meteo, configurazione, sfondo | Raspberry Pi 3B, nascosta, senza monitor |
| `tablet/` | app Flutter Android: solo interfaccia | tablet ASUS P00C, fisso nella stanza |
| `telefono/` | app Flutter Android: comandi e impostazioni | Samsung Galaxy S26 |

La Pi è l'unica fonte di verità. Il tablet disegna e basta. Il telefono scrive le impostazioni, sempre passando dalla Pi.

## Dove stanno le informazioni

Non inventare valori: sono già scritti.

| Cosa serve sapere | File |
| --- | --- |
| Perché esiste, a chi serve | `docs/VISIONE.md` |
| Griglia, colori, tipografia, raggi, durate, sfondo sfocato | `docs/DESIGN.md` |
| Schermate, posizioni esatte in dp, gesti | `docs/STRUTTURA.md` |
| Moduli, dati, API, WebSocket, file di configurazione | `docs/FUNZIONI.md` |
| Installazione Pi, ADB del tablet, mappa della rete, limiti | `docs/PIATTAFORMA.md` |
| App del telefono, scoperta della Pi, testi di errore | `docs/APP_TELEFONO.md` |
| Ordine del lavoro e verifiche | `docs/ROADMAP.md` |

## Fatti misurati (non cambiarli senza misurarli di nuovo)

- Tablet: ASUS P00C, Android 7.0 API 24, `arm64-v8a`, **1280 × 800 px a 160 dpi** (1 dp = 1 px), 59,99 Hz, 2 GB di RAM. Seriale ADB `G6NPCV0169543SZ`. In uso sta su un alimentatore 5 V / 2 A; il cavo USB al PC serve solo per installare.
- Telefono: Samsung Galaxy S26, Android 16, One UI 8.5, 1080 × 2340.
- Pi: 3B, ARMv7, 1 GB di RAM, **Raspberry Pi OS Lite 32 bit (Trixie)**. Non ancora in rete. Dart non si installa sulla Pi: si compila sul Mac con `--target-os=linux --target-arch=arm`.
- Rete: `192.168.99.0/24`, gateway `.1` (router virtuale, sempre acceso). Pi prevista su `.150` (libero, da prenotare). Bridge Hue: esiste, IP non ancora noto.
- Le misure di dettaglio sono in `docs/PIATTAFORMA.md`.

## Regole di lavoro

1. **Documentazione prima del codice.** Se una decisione cambia, si aggiorna il documento nello stesso lavoro. Il codice che contraddice `docs/` è un errore.
2. **Una cartella, un programma.** Non mettere codice condiviso fuori dalle tre cartelle. Se serve un pezzo comune, si duplica ciò che è piccolo e si documenta la scelta.
3. **Niente codice nel posto sbagliato.** La Pi non usa Flutter. Il tablet non legge la configurazione. Il telefono non parla mai con il tablet.
4. **Rispetta `docs/DESIGN.md`.** Misure in dp esatte, griglia, raggi, opacità, durate. Non aggiungere colori, ombre o animazioni fuori tabella.
5. **Prestazioni prima di tutto.** Il tablet è del 2016, la Pi è del 2016. Un frame del tablet deve stare sotto 40 ms, il servizio della Pi sotto 80 MB di RAM.
6. **Solo le librerie ammesse.** Pi: `shelf`, `shelf_web_socket`, `http`, `image`, `args`. Tablet: `web_socket_channel`, `just_audio` (dalla tappa 8). Telefono: `http`, `web_socket_channel`, `nsd` o `multicast_dns`, `image_picker`, `qr_flutter`, `mobile_scanner`. Una libreria in più richiede una riga scritta in questo file.
7. **Niente rete nei test.** I test usano dati locali. Le prove con Hue, meteo e Pi vera si fanno a mano, non nei test automatici.
8. **Le modifiche alla configurazione si validano prima di scrivere.** Scrittura atomica: file temporaneo e rename.
9. **Non toccare la configurazione del sistema** (router, tablet, Pi) senza chiedere. I comandi distruttivi su ADB e su systemd si propongono, non si eseguono di nascosto.

## Comandi

```bash
# Pi (Dart, nessuna UI). Si compila sul Mac per la Pi:
cd pi && dart pub get && dart analyze
cd pi && dart run bin/lumenos.dart --config ./config/config.json
cd pi && dart compile exe --target-os=linux --target-arch=arm bin/lumenos.dart -o build/lumenos-arm
scp build/lumenos-arm pi@192.168.99.150:/opt/lumenos/lumenos

# Tablet (Android 7, solo arm64, Impeller spento)
cd tablet && flutter pub get && flutter analyze
cd tablet && flutter build apk --release --target-platform android-arm64
adb install -r tablet/build/app/outputs/flutter-apk/app-release.apk

# Telefono (Android 16)
cd telefono && flutter pub get && flutter analyze
cd telefono && flutter build apk --release
```

Il comando ADB è `/opt/homebrew/bin/adb`. Un solo tablet è collegato: nessun `-s` necessario, ma se ne compaiono due, usare il seriale.

## Come si verifica

Il controllo minimo per ogni modifica:

- Pi: `dart analyze` pulito, servizio avviato, `curl http://localhost:8080/salute` risponde.
- Tablet: `flutter analyze` pulito, APK installato, app avviata, tre pagine che scorrono.
- Telefono: `flutter analyze` pulito, APK installato, `GET /stato` che arriva.

Le verifiche di tappa sono in `docs/ROADMAP.md`. Ogni tappa finisce con le sue misure, non con un giudizio a occhio.

## Cosa non fare mai

- Non ricalcolare la sfocatura dello sfondo sul tablet: arriva già pronta dalla Pi.
- Non usare `BackdropFilter`, `ImageFiltered` o `saveLayer` grandi sul tablet.
- Non animare niente in loop.
- Non aggiungere schermate, menu, login, database, analytics o traduzioni: non sono richiesti.
- Non alzare `targetSdk` del tablet oltre 24: Android 7 è l'unico bersaglio.
- Non mettere coordinate, IP, username del bridge o token nel codice: stanno in `config/config.json` e `config/segreto.txt` sulla Pi.
- Non scrivere codice prima che la tappa corrispondente della roadmap sia aperta.

## Stato attuale

Siamo alla **tappa 1**: solo documentazione. Non esiste codice. La prossima tappa è il prototipo dell'interfaccia in `tablet/` con dati finti.

Aperto: IP del bridge Hue, prima accensione della Pi (immagine e passi in `docs/PIATTAFORMA.md` 1.1), formato e quantità dei file musicali. I file li carica l'utente via `rsync`.
