# `pi/` — il cervello

Programma che gira sulla Raspberry Pi 3B, senza monitor. Non ha interfaccia grafica: ha solo dati, regole e una piccola API HTTP/WebSocket.

## Responsabilità

- tenere lo stato vero: ora, meteo, luci, aspetto, musica;
- parlare con il bridge Hue (rete locale) e con Open-Meteo (internet);
- leggere e scrivere `config/config.json`;
- ritagliare lo sfondo in 16:10, ridurlo a 1280 × 800, sfocarlo una volta sola e servirlo;
- tenere il token dei client e accettare l'associazione del telefono;
- mandare lo stato a tablet e telefono su WebSocket.

## Non fa

- non disegna niente;
- non parla con il tablet se non per servire dati;
- non accetta scritture di impostazioni da nessuno tranne il telefono;
- non usa Flutter.

## Contenuto previsto (tappa 3)

```
pi/
├── pubspec.yaml
├── bin/lumenos.dart          # avvio, lettura argomenti, systemd
├── lib/
│   ├── stato.dart            # modello dello stato e seq
│   ├── server.dart           # HTTP + WebSocket
│   ├── config.dart           # lettura/scrittura atomica
│   ├── modulo_orologio.dart
│   ├── modulo_meteo.dart
│   ├── modulo_luci.dart
│   ├── modulo_aspetto.dart   # sfocatura e versione sfondo
│   └── modulo_musica.dart    # vuoto
└── test/
```

## Dipendenze ammesse

`shelf`, `shelf_web_socket`, `http`, `image` (per la sfocatura), `args`. Nient'altro senza una ragione scritta.

## Comandi

```bash
dart pub get
dart run bin/lumenos.dart --config ./config/config.json
dart compile exe bin/lumenos.dart -o lumenos
```

Ascolta su `0.0.0.0:8080`. In rete si raggiunge a `lumenos.local` o all'indirizzo prenotato **192.168.99.150** (vedi `../docs/PIATTAFORMA.md` per la mappa della rete e la scoperta del primo avvio).

Dettagli di installazione e systemd in `../docs/PIATTAFORMA.md`.
