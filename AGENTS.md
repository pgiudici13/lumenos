# AGENTS.md

Guida per chi lavora su LumenOS. Vale per agenti e per persone. Leggi questo file prima di toccare il codice.

## Cos'è LumenOS

Dashboard da camera in tre programmi. Ognuno ha la sua cartella:

| Cartella | Cosa è | Dove gira |
| --- | --- | --- |
| `backend/` | servizio Dart senza interfaccia: stato, Hue, meteo, configurazione, sfondo, musica | macchina virtuale Linux su un mini PC |
| `tablet/` | app Flutter Android: solo interfaccia | tablet ASUS P00C, fisso nella stanza |
| `telefono/` | app Flutter Android: comandi e impostazioni | Samsung Galaxy S26 |

Il backend è l'unica fonte di verità. Il tablet disegna e basta. Il telefono scrive le impostazioni, sempre passando dal backend. La Raspberry Pi non fa più parte del progetto.

## Dove stanno le informazioni

Non inventare valori: sono già scritti.

| Cosa serve sapere | File |
| --- | --- |
| Perché esiste, a chi serve | `docs/VISIONE.md` |
| Griglia, colori, tipografia, raggi, durate, sfondo sfocato | `docs/DESIGN.md` |
| Guida dello stile del vetro (Liquid Glass) | `docs/LIQUID-GLASS.md` |
| Regole della griglia: solo tile intere, niente doppioni | `docs/FUNZIONI.md` §5 |
| Schermate, posizioni esatte in dp, gesti | `docs/STRUTTURA.md` |
| Come il tablet parlerà con il backend | `tablet/lib/collegamento/cliente_backend.dart` |
| Moduli, dati, API, WebSocket, file di configurazione | `docs/FUNZIONI.md` |
| Framework del backend, struttura, regole di costruzione | `docs/BACKEND.md` |
| Piano del backend, dodici passi della tappa 3 | `docs/PIANO-BACKEND.md` |
| Installazione della VM, ADB del tablet, mappa della rete, limiti | `docs/PIATTAFORMA.md` |
| App del telefono, scoperta del backend, testi di errore | `docs/APP_TELEFONO.md` |
| Ordine del lavoro e verifiche | `docs/ROADMAP.md` |

## Fatti misurati (non cambiarli senza misurarli di nuovo)

- Tablet: ASUS P00C, Android 7.0 API 24, `arm64-v8a`, **1280 × 800 px a 160 dpi** (1 dp = 1 px), 59,99 Hz, 2 GB di RAM. Seriale ADB `G6NPCV0169543SZ`. In uso sta su un alimentatore 5 V / 2 A; il cavo USB al PC serve solo per installare.
- Telefono: Samsung Galaxy S26, Android 16, One UI 8.5, 1080 × 2340.
- Mini PC: **Linux, sempre acceso**. Architettura **da verificare** con `uname -m` (`aarch64` o `x86_64`): non scrivere un valore prima di averlo letto.
- Container del backend: Debian 13 minimale, Docker, 2 vCPU, **512 MB di RAM**, processo sotto 150 MB.
- Rete: `192.168.99.0/24`, gateway `.1` (router virtuale, sempre acceso). Backend previsto su `.150`, riservato al MAC della scheda del mini PC. Bridge Hue: esiste, IP non ancora noto.
- Le misure di dettaglio sono in `docs/PIATTAFORMA.md`.

## Regole di lavoro

1. **Documentazione prima del codice.** Se una decisione cambia, si aggiorna il documento nello stesso lavoro. Il codice che contraddice `docs/` è un errore.
2. **Una cartella, un programma.** Non mettere codice condiviso fuori dalle tre cartelle. Se serve un pezzo comune, si duplica ciò che è piccolo e si documenta la scelta.
3. **Niente codice nel posto sbagliato.** Il backend non usa Flutter. Il tablet non legge la configurazione. Il telefono non parla mai con il tablet.
4. **Rispetta `docs/DESIGN.md`.** Misure in dp esatte, griglia, raggi, opacità, durate. Non aggiungere colori, ombre o animazioni fuori tabella.
5. **Prestazioni prima di tutto** sul tablet: un frame sotto 40 ms, una sola immagine di sfondo in memoria, nessun calcolo di pixel nell'app. Il backend ha risorse in abbondanza: lì contano la correttezza e la stabilità, non il risparmio.
6. **Solo le librerie ammesse.** Backend: `shelf`, `shelf_router`, `shelf_web_socket`, `http`, `image`, `args`. Tablet: `web_socket_channel`, `just_audio` (dalla tappa 8). Telefono: `http`, `web_socket_channel`, `nsd` o `multicast_dns`, `image_picker`, `qr_flutter`, `mobile_scanner`. Una libreria in più richiede una riga scritta in questo file.
7. **Niente rete nei test.** I test usano dati locali. Le prove con Hue, meteo e VM vera si fanno a mano, non nei test automatici.
8. **Le modifiche alla configurazione si validano prima di scrivere.** Scrittura atomica: file temporaneo e rename.
9. **Non toccare il sistema** (router, tablet, mini PC, VM) senza chiedere. I comandi distruttivi su ADB, su systemd e sugli snapshot si propongono, non si eseguono di nascosto.

## Comandi

```bash
# Backend (Dart, nessuna UI). Si compila sul Mac per la VM:
cd backend && dart pub get && dart analyze
cd backend && dart run bin/lumenos.dart --config ./config/config.json
cd backend && dart compile exe --target-os=linux --target-arch=arm64 bin/lumenos.dart -o build/lumenos
# su VM x86_64: --target-arch=x64
scp build/lumenos vm:/tmp/lumenos

# Tablet (Android 7, solo arm64, Impeller spento)
cd tablet && flutter pub get && flutter analyze
cd tablet && flutter build apk --release --target-platform android-arm64
adb install -r tablet/build/app/outputs/flutter-apk/app-release.apk

# Telefono (Android 16)
cd telefono && flutter pub get && flutter analyze
cd telefono && flutter build apk --release
```

Il comando ADB è `/opt/homebrew/bin/adb`. Un solo tablet è collegato: nessun `-s` necessario, ma se ne compaiono due, usare il seriale.

L'SDK Dart su questo Mac è dentro Flutter: `export PATH=/tmp/flutter-sdk/flutter/bin:$PATH` (Dart 3.14.3).

## Come si verifica

Il controllo minimo per ogni modifica:

- Backend: `dart analyze` pulito, servizio avviato, `curl http://localhost:8080/salute` risponde.
- Tablet: `flutter analyze` pulito, APK installato, app avviata, tre pagine che scorrono.
- Telefono: `flutter analyze` pulito, APK installato, `GET /stato` che arriva.

Le verifiche di tappa sono in `docs/ROADMAP.md`. Ogni tappa finisce con le sue misure, non con un giudizio a occhio.

## Cosa non fare mai

- Non ricalcolare la sfocatura dello sfondo sul tablet: arriva già pronta dal backend.
- `BackdropFilter` è ammesso **solo dentro `Vetro`**, sui pannelli, con `sigma` massimo **6** (3,6 sui controlli piccoli) e sempre con la via d'uscita "Vetro leggero" (sigma 0) nelle impostazioni. Il centro di controllo non sfoca mai (`senzaSfocatura: true`). Niente `ImageFiltered`, niente `saveLayer` grandi.
- Non animare niente in loop.
- La sfocatura dei pannelli vive solo da fermo: `MovimentoSchermo` la spegne durante scorrimenti e trascinamenti.
- Il valore che segue il dito (cursori del centro di controllo) vive in un `ValueNotifier` locale: niente `notifyListeners` dello stato a ogni pixel, il valore vero si chiude al rilascio.
- I caratteri stanno in `assets/fonts/` e sono registrati in `pubspec.yaml`: aggiungerne uno vuol dire aggiungerlo anche a `FontCorrente.nomi` e a `docs/DESIGN.md`.
- Non aggiungere schermate, menu, login, database, analytics o traduzioni: non sono richiesti.
- Non alzare `targetSdk` del tablet oltre 24: Android 7 è l'unico bersaglio.
- Non mettere coordinate, IP, username del bridge o token nel codice: stanno in `/srv/lumenos/config/`.
- Non usare `WRITE_SETTINGS` sul tablet: la luminosità è quella della finestra.
- La versione a schermo si cambia in un posto solo: `lib/versione.dart`. Non scriverla a mano nelle schermate.
- Non aprire app di Android con una libreria: c'è già il canale del sistema in `MainActivity.kt`.
- Non impostare PIN, sequenza o password sul tablet: il blocco sicuro non si toglie. La Home sta sopra la schermata di blocco con `FLAG_SHOW_WHEN_LOCKED` e `FLAG_DISMISS_KEYGUARD`.
- La luminosità non si abbassa da sola: nessun timer di attenuazione e nessun sensore di luce.
- Le scelte dell'utente stanno in `files/config_locale.json` (canale `com.lumenos.screen/dati`), mai in una libreria di preferenze. Ogni campo nuovo va aggiunto a `esporta`/`importa` in `lib/salvataggio/copia_configurazione.dart`, con un valore di riserva.
- Un aggiornamento non deve cancellare i dati: provare sempre con `adb install -r`, mai con `adb uninstall`.
- Non scrivere codice prima che la tappa corrispondente della roadmap sia aperta.

## Stato attuale

**Tappa 2 chiusa**: il tablet ha l'interfaccia completa (griglia modificabile con pressione lunga e scambio di posto, Home che si apre in schermata di blocco con la tendina dell'orologio, impostazioni come pagina intera, luci raggruppate con i colori, centro di controllo con luminosità e volume, vetro sfocato solo da fermo con fallback leggero, otto caratteri) e dati finti (tre pagine in loop, sfondo a quattro profili, dodici slot, otto widget, vetro scuro, animazioni) e gira sul ASUS P00C. Ha anche una personalizzazione locale: carattere, disposizione, sfondo e tinta, orologio (formato orizzontale, verticale o analogico, con carattere suo), movimento, più il centro di controllo dall'alto e le impostazioni dal basso. Lo stato di partenza è **Backend non collegato**: il tablet non finge di essere connesso e il meteo non lo chiede lui. Dettagli e cose rimaste in `docs/ROADMAP.md`.

La **tendina delle app** (scorrimento verso l'alto) mostra le app di LumenOS e la cartella delle app di Android: LumenOS è il launcher del tablet. Le pillole di Android passano dal canale `com.lumenos.screen/sistema` di `MainActivity.kt`, non da una libreria. La versione a schermo sta in `lib/versione.dart`: oggi **alpha 0.6**.

Le **scelte restano** dopo un aggiornamento: sono in `files/config_locale.json`, nella memoria privata dell'app, lette da `Stato.caricaConfigurazione()` prima di `runApp` e scritte 400 ms dopo ogni cambio (canale `com.lumenos.screen/dati`, nessuna libreria). Lo schermo non si abbassa da solo e non ha la luminosità automatica: conta solo il cursore.

**Tappa 3 chiusa, tappa 4 aperta**: il backend ha tutti i passi del piano (scheletro, stato con `seq` e fotografia su disco, WebSocket, orologio, configurazione, meteo, luci Hue, sfondo statico, griglia, musica, token), 71 test verdi (backend, `dart test`) e 31 test verdi (tablet, `flutter test`), container Docker da 4,4 MB di RAM, `/stato` in 1,5 ms. Il tablet usa `ClienteWebSocket` e mostra i dati veri del backend; `lib/dati_finti.dart` resta solo come base di prova e per i test. La cartella `telefono/` ha `API.md` e `README.md`, nessun codice.

Il collegamento è reale: `ClienteWebSocket` in `lib/collegamento/cliente_backend.dart` (stato dal WebSocket, comandi HTTP), `ClienteFinto` resta per i test. L'indirizzo predefinito 192.168.99.150 in `ConfigurazioneCollegamento.predefinita` è solo la riserva quando manca `/sdcard/lumenos.json`: il valore vero arriva dal telefono. Il tablet manda i comandi delle luci (`PUT /luci`) al backend e **non** parla mai con Hue.

La **videosorveglianza** (base) è in `backend/lib/modulo_videosorveglianza.dart` e `tablet/lib/videosorveglianza/`: foto singole dalla fotocamera frontale via Camera2 nel canale `com.lumenos.screen/videosorveglianza` di `MainActivity.kt`, permesso `CAMERA`, schermata a tutto schermo dalla tendina. `videosorveglianza.attiva: true` nel pacchetto è lo stato di avvio; accensione e spegnimento si comandano dalla pagina del tablet. La prova del bridge (`POST /luci/prova`) non usa mai il gruppo Hue: manda i comandi luce per luce e salva la mappa id+nome in configurazione. Dettagli in `docs/FUNZIONI.md` §7b.

Aperto: installazione dell'SDK Dart sul Mac (oggi manca), architettura del mini PC (`uname -m`), IP del bridge Hue, formato e quantità dei file musicali. Il backend gira in un **container da 512 MB**, non in una VM da 2 GB.
