# `backend/` — il cervello

Programma Dart che gira su una macchina virtuale Linux su un mini PC. Non ha interfaccia grafica: solo dati, regole e una piccola API HTTP/WebSocket.

La Raspberry Pi non fa più parte del progetto. Il cervello non ha bisogno di hardware dedicato: Hue e Open-Meteo si raggiungono dalla rete.

## Responsabilità

- tenere lo stato vero: ora, meteo, luci, aspetto, musica;
- parlare con il bridge Hue (rete locale) e con Open-Meteo (internet);
- leggere e scrivere `config/config.json`;
- ritagliare lo sfondo in 16:10, ridurlo a 1280 × 800, sfocarlo e metterlo in cache;
- tenere il token dei client e accettare l'associazione del telefono;
- mandare lo stato a tablet e telefono su WebSocket;
- servire i file musicali con `Range`.

## Non fa

- non disegna niente;
- non decodifica audio: la musica si riproduce sul tablet;
- non accetta scritture di impostazioni da nessuno tranne il telefono;
- non usa Flutter.

## Contenuto previsto (tappa 3)

```
backend/
├── pubspec.yaml
├── bin/lumenos.dart          # avvio, argomenti, segnali
├── lib/
│   ├── stato.dart            # modello dello stato e seq
│   ├── server.dart           # HTTP + WebSocket
│   ├── config.dart           # lettura e scrittura atomica
│   ├── modulo_orologio.dart
│   ├── modulo_meteo.dart
│   ├── modulo_luci.dart
│   ├── modulo_aspetto.dart   # ritaglio, sfocatura, versione sfondo
│   └── modulo_musica.dart    # elenco e Range
└── test/
```

## Dipendenze ammesse

`shelf`, `shelf_router`, `shelf_web_socket`, `http`, `image`, `args`. Nient'altro senza una ragione scritta in `../AGENTS.md`.

## Comandi

```bash
dart pub get
dart run bin/lumenos.dart --config ./config/config.json
dart analyze

# dal Mac, per la VM
dart compile exe --target-os=linux --target-arch=arm64 bin/lumenos.dart -o build/lumenos
# su VM x86_64 usare --target-arch=x64
```

Ascolta su `0.0.0.0:8080`. In rete si raggiunge a `lumenos.local` o all'indirizzo prenotato **192.168.99.150**.

Installazione della VM, systemd e aggiornamento: `../docs/PIATTAFORMA.md`. Scelte di framework e API: `../docs/BACKEND.md`.
