# `telefono/` — il comando

App Flutter Android. È l'unico modo per cambiare LumenOS. Tutto passa dal backend.

## Responsabilità

- mostrare lo stato in tempo reale (stessi dati del tablet);
- comandare le luci;
- cambiare l'aspetto del tablet: sfondo, luminosità, attenuazione, riduci movimento;
- scrivere le impostazioni nel backend: coordinate, bridge Hue, nomi delle luci;
- associarsi al backend e generare il codice QR per il tablet;
- dire con chiarezza quando il backend non risponde.

## Non fa

- non parla con il tablet;
- non parla con Hue o Open-Meteo;
- non ha la grafica del tablet e non ne replica le schermate;
- non aggiorna i programmi e non spegne la VM.

## Contenuto previsto (tappa 7)

```
telefono/
├── pubspec.yaml
├── lib/
│   ├── main.dart
│   ├── rete/                 # scoperta Pi, client HTTP + WebSocket, token
│   ├── pagine/stato.dart
│   ├── pagine/luci.dart
│   ├── pagine/aspetto.dart
│   ├── pagine/impostazioni.dart
│   └── qr/                   # generazione QR per il tablet
└── android/
```

## Comandi

```bash
flutter pub get
flutter build apk --release
```

Rotte usate: quelle in `../docs/FUNZIONI.md`. Testi di errore: `../docs/APP_TELEFONO.md`.
