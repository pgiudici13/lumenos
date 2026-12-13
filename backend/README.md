# `backend/` — il servizio

Programma Dart che gira in un container Linux da 512 MB. Non ha interfaccia grafica: solo dati, regole e una piccola API HTTP/WebSocket.

## Responsabilità

- tenere lo stato vero: ora, data, meteo, luci, aspetto, griglia, orologio Home, musica, videosorveglianza;
- parlare con il bridge Hue (rete locale) e con Open-Meteo (internet);
- leggere e scrivere `config/config.json`;
- ritagliare lo sfondo in 16:10, ridurlo a 1280 × 800, sfocarlo una volta sola e metterlo in cache;
- tenere il token dei client e accettare l'associazione del telefono;
- mandare lo stato a tablet e telefono su WebSocket;
- servire i file musicali con `Range`.

## Non fa

- non disegna niente;
- non decodifica audio: la musica si riproduce sul tablet;
- non accetta scritture di impostazioni da nessuno tranne il telefono;
- non usa Flutter.

## Contenuto

```
backend/
├── pubspec.yaml
├── bin/lumenos.dart          # avvio, argomenti, segnali
├── lib/
│   ├── stato.dart            # modello dello stato e seq
│   ├── server.dart           # HTTP + WebSocket
│   ├── config.dart           # lettura, validazione, scrittura atomica
│   ├── modulo_orologio.dart  # ora e data di Roma
│   ├── modulo_meteo.dart     # Open-Meteo, cache, nuovi tentativi
│   ├── modulo_luci.dart      # Philips Hue v1
│   ├── modulo_aspetto.dart   # da fare (solo immagine statica)
│   └── modulo_musica.dart    # elenco, Range, posizione
├── config/config.esempio.json
├── tool/prova_collegamento.dart
├── test/
├── Dockerfile
├── compose.yaml
├── crea_pacchetto.sh        # pacchetto pronto per il mini PC
└── pacchetto/               # Dockerfile runtime, compose, installa.sh, INSTALLA.md
```

Tutti i passi del piano fatti (`../docs/PIANO-BACKEND.md`): 71 test verdi, binario AOT, container Docker.

Rotte: `GET /salute` (libera), `POST /associa`, `GET /stato` e le sue parti, `GET`/`PUT /config`, `PUT /luci/bridge`, `PUT /griglia`, `GET`/`POST /sfondo`, `PUT /luci` e `POST /luci/<id>`, `POST /prova`, `POST /meteo/aggiorna`, `GET /musica/elenco`, `GET /musica/brano/<id>`, `POST /musica/...`, `GET|PUT /videosorveglianza/stato`, `GET|POST /videosorveglianza/frame`, `POST /videosorveglianza/movimento`; WebSocket su `/ws` e `/stream`.

Tutto tranne `/salute` e `/associa` vuole `Authorization: Bearer <token>`. Il token sta in `config/segreto.txt` (permessi `600`). `--senza-token` esiste solo per le prove in locale.

## Dipendenze ammesse

`shelf`, `shelf_router`, `shelf_web_socket`, `http`, `image`, `args`. In più `web_socket_channel` (tipi del WebSocket, arriva con `shelf_web_socket`) e `test` per i test. Nient'altro senza una ragione scritta in `../AGENTS.md`.

## Comandi

```bash
export PATH=/tmp/flutter-sdk/flutter/bin:$PATH   # su questo Mac

cd backend
dart pub get
dart analyze
dart test

# prova locale
dart run bin/lumenos.dart --config config/config.esempio.json --porta 8080
curl http://localhost:8080/salute
dart run tool/prova_collegamento.dart ws://127.0.0.1:8080/ws 70

# container
docker compose up -d --build
docker compose logs -f

# binario AOT per un'altra macchina
dart compile exe --target-os=linux --target-arch=x64 bin/lumenos.dart -o build/lumenos

# pacchetto per il mini PC (arm64 + x64, Dockerfile, compose, installa.sh)
./crea_pacchetto.sh   # → dist/lumenos-<versione>-linux.tar.gz
```

Ascolta su `0.0.0.0:8080`. In rete si raggiunge a `lumenos.local` o all'indirizzo prenotato **192.168.99.150**.

Installazione e rete: `../docs/PIATTAFORMA.md`. Scelte di framework e API: `../docs/BACKEND.md`. Piano e stato dei passi: `../docs/PIANO-BACKEND.md`.
