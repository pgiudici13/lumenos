# `telefono/` — app di comandi

App Flutter Android per Samsung Galaxy S26. Non disegna la grafica del tablet:
ha liste, cursori, griglia di configurazione e anteprima.

**Stato: cartella vuota.** L'app non è ancora iniziata (tappa 4). Questo file e
`API.md` sono la base da cui partire.

## Cosa farà

- vedere lo stato in tempo reale dal WebSocket;
- luci: gruppo e singole, luminosità, colore, prova del bridge;
- aspetto del tablet: sfondo, luminosità, riduci movimento;
- griglia dei widget: trascinare, aggiungere, togliere, ridimensionare;
- orologio Home: dimensione, peso, colore, allineamento, anno;
- impostazioni: coordinate e luogo del meteo, IP del bridge, indirizzo e token
  del backend.

## API

Le rotte, i formati e gli esempi sono in `API.md`. Il backend è la sola fonte
di verità: il telefono non parla con il tablet, non parla con Hue e non parla
con Open-Meteo.

## Collegamento

1. `GET /salute` per trovare il backend nella rete `192.168.99.0/24`.
2. `POST /associa` nei primi 10 minuti per ricevere il token.
3. `ws://<host>:8080/ws` per lo stato, HTTP per i comandi.
4. Al tablet: inviare `{"url": "...", "token": "..."}` nel file
   `/sdcard/lumenos.json` (oggi a mano, poi con il codice QR).

## Vincoli

- `minSdkVersion 26`; verticale; aree di tocco 48.
- Librerie ammesse: `http`, `web_socket_channel`, `nsd` o `multicast_dns`,
  `image_picker`, `qr_flutter`, `mobile_scanner`.
- Il telefono non parla mai direttamente con il tablet.
