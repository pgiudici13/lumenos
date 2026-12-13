# Piano del backend (tappa 3)

Come si costruisce il backend. Un passo alla volta, ognuno con la sua verifica.

## 1. Vincoli nuovi (12 dicembre)

| Voce | Valore | Nota |
| --- | --- | --- |
| Dove gira | **container Docker** sul mini PC, non più VM da 2 GB | `backend/Dockerfile` e `backend/compose.yaml` |
| RAM | **512 MB** per tutto il backend | il processo deve stare sotto **150 MB**; il resto è margine per decodifica immagini e cache |
| CPU | 2 vCPU | |
| Disco | 4 GB per il sistema, più il disco dati `/srv/lumenos` | |
| Porta | 8080 | una sola porta, HTTP e WebSocket |
| Rete | solo `192.168.99.0/24` in questa fase | l'accesso da fuori Wi-Fi è un passo dopo (vedi §6) |

Il container è più leggero della VM: niente kernel suo, avvio in meno di un secondo, e il limite di 512 MB si applica con `limits.memory=512MiB`. Per questo il piano taglia tutto ciò che può far crescere la memoria senza serve.

### Cosa cambia rispetto a `docs/BACKEND.md` e `docs/PIATTAFORMA.md`

1. **La VM da 2 GB diventa un container Docker da 512 MB.** `Dockerfile` e `compose.yaml` stanno in `backend/`.
2. **Per ora solo immagine statica.** `image` legge PNG, JPEG, GIF, WebP, BMP, TIFF, non MP4: il video richiederebbe `ffmpeg` nel container, che non è una libreria Dart ammessa. Decisione del 12 dicembre: si fa **solo la foto statica**, niente video, niente gradiente animato, niente sequenza. Se un giorno serve, si aggiunge `ffmpeg` e lo si scrive in `AGENTS.md`.
3. **Lo sfondo sfocato si calcola un frame per volta e si scrive su disco**: in 512 MB non si tengono in memoria 12 frame da 1280 × 800.
4. **Due nomi di rotta da tenere uguali al tablet.** Il tablet chiama `ws://.../ws` (non `/stream`) e manda `PUT /luci` con `{gruppo:"tutte", acceso, luminosita}` oppure `{luce:"4", acceso, luminosita}`. Il backend serve **entrambi** i nomi: `/ws` e `/stream`, `PUT /luci` e `POST /luci/gruppo`.

## 2. Budget di memoria

| Voce | Stima |
| --- | --- |
| Binario Dart AOT in esecuzione (shelf + WebSocket) | 35–60 MB |
| Stato in memoria (JSON già pronto per l'invio) | sotto 1 MB |
| Decodifica di una foto 8 MB → 1280 × 800 RGBA | circa 4 MB per copia; picco 40–60 MB durante il ridimensionamento |
| Sfocatura di un frame (copia + blur) | +10–20 MB per un frame alla volta |
| **Tetto del processo** | **150 MB**; se lo supera, è un errore da correggere |

Regole che seguono dal budget:

- una sola immagine decodificata per volta, poi `dispose` e via;
- i frame si scrivono in `cache/sfondo_frames/` e si servono da disco, non dalla RAM;
- niente cache di risposte HTTP in memoria: i file stanno su disco;
- il WebSocket tiene solo l'ultimo stato, non una coda di messaggi.

## 3. I passi

Ordine di lavoro. Ogni passo finisce con la sua verifica; non si passa al successivo se la verifica non è verde.

### Passo 0 — SDK e scheletro (mezz'ora)

- Installare l'SDK Dart sul Mac (`brew install dart`), che oggi manca: senza SDK non si può fare `dart analyze`.
- `backend/pubspec.yaml` con SDK `^3.5.0` e le sei dipendenze ammesse: `shelf`, `shelf_router`, `shelf_web_socket`, `http`, `image`, `args`.
- `bin/lumenos.dart`: legge `--config`, `--porta`, `--dati`; avvia il server; chiude bene su `SIGINT`/`SIGTERM`.
- `lib/server.dart`: pipeline `shelf` con log, token e rotte. Solo `GET /salute`.
- `lib/config.dart`: legge il file, applica i valori di riserva, non va in crash se il file manca o è rotto.

**Verifica:** `dart analyze` pulito; `dart run bin/lumenos.dart --config ./config/config.json`; `curl http://localhost:8080/salute` risponde `{"app":"lumenos","versione":1}`; con un file di configurazione rotto il servizio parte lo stesso.

### Passo 1 — Stato, `seq`, fotografia su disco

- `lib/stato.dart`: modello immutabile con ora, data, meteo, luci, aspetto, griglia, orologio Home, musica; `copyWith`; `seq` che cresce a ogni invio.
- Un solo punto di scrittura: `aggiorna(...)` calcola il nuovo stato, lo salva in `cache/stato.json` (scrittura atomica) e lo manda ai client.
- All'avvio: se c'è `cache/stato.json`, lo stato parte da lì.

**Verifica:** test locale: due `aggiorna` danno `seq` 1 e 2; dopo un riavvio del processo `GET /stato` mostra gli stessi dati di prima.

### Passo 2 — WebSocket e invio dello stato

- `lib/server.dart`: `GET /ws` e `GET /stream` (stesso gestore). Alla connessione manda subito lo stato intero.
- Invio a tutti i client a ogni cambio, con `seq`. Un client lento (8 messaggi indietro) viene saltato.
- `GET /stato`, `GET /stato/aspetto`, `GET /stato/griglia`, `GET /stato/orologio_home`.

**Verifica:** un client di prova riceve lo stato alla connessione e un messaggio nuovo dopo un cambio; `curl /stato` e il messaggio WebSocket hanno gli stessi valori.

### Passo 3 — Orologio

- `lib/modulo_orologio.dart`: ora di `Europe/Rome` calcolata a mano dall'UTC (niente pacchetti in più), formato `HH:mm`, data in italiano, `anno` da configurazione.
- Timer sullo scatto del minuto, più uno all'avvio.

**Verifica:** il messaggio cambia al minuto; con la VM in UTC l'ora inviata è quella di Roma; un cambio di ora non manda più di un messaggio.

### Passo 4 — Configurazione (`GET`/`PUT /config`)

- Validazione campo per campo: un valore sbagliato usa quello di riserva, il resto resta.
- Campi sconosciuti ignorati in lettura, conservati in scrittura.
- Scrittura atomica: file temporaneo nella stessa cartella, `rename`.
- Dopo una scrittura valida, il backend ricarica e manda lo stato nuovo.

**Verifica:** test: `PUT` con un campo rotto non rompe il file; lettura e riscrittura non perdono i campi sconosciuti; due scritture in fila non lasciano file a metà.

### Passo 5 — Meteo (Open-Meteo)

- `lib/modulo_meteo.dart`: una richiesta ogni 12 minuti, una sola in corso, timeout 8 s.
- `weather_code` WMO → gli 8 nomi fissi; `validita`, `aggiornato`.
- Cache dell'ultima risposta valida su disco; errore → si tengono i dati vecchi, nuovo tentativo dopo 2, 5, 15 minuti.
- `POST /meteo/aggiorna` per il tablet.

**Verifica:** senza rete il servizio resta su e `stato.meteo.valido` è `false`; con rete i valori arrivano; una seconda richiesta durante la prima viene saltata.

### Passo 6 — Luci (Hue v1)

- `lib/modulo_luci.dart`: `PUT http://<ip>/api/<user>/groups/<id>/action` e `/lights/<id>/state`, timeout 2 s.
- Conversione `bri = round(1 + percentuale × 253 / 100)`; percentuale 0 spegne.
- Lettura dello stato ogni 10 s; comando scritto subito nello stato e inviato ai client, senza aspettare il bridge.
- Comando fallito: nuovo tentativo dopo 5 s, massimo 3 volte.
- Rotte: `PUT /luci` (corpo del tablet: `{gruppo:"tutte"}` o `{luce:id}`), `POST /luci/gruppo`, `POST /luci/{id}`, `POST /prova`.
- Senza `bridge_ip`/`bridge_username` il modulo è `non_configurato`: comandi spenti, nessun errore.

**Verifica:** con un finto bridge locale (server di prova sulla porta 80) i comandi arrivano con il `bri` giusto; senza bridge lo stato è `non_configurato` e il servizio resta su.

### Passo 7 — Aspetto e sfondo

- `lib/modulo_aspetto.dart`: `POST /sfondo` accetta PNG/JPEG fino a 8 MB.
- Ritaglio 16:10, riduzione a **1280 × 800**, velo e sfocatura **una volta sola**, salvataggio in `cache/sfondo_sfocato_<hash>.png`.
- Se l'hash non cambia, non si rifà niente. `GET /sfondo?v=<n>` con `ETag` = versione e `304` se il client ha già quella versione.
- Gradiente animato: 12 frame generati in `cache/sfondo_frames/` (più avanti; la rotta `GET /sfondo/frame/<n>` non è ancora scritta).
- `aspetto` nello stato: `versione_sfondo`, `luminosita`, `riduci_movimento`.

**Verifica:** carico due volte la stessa foto: la seconda non rifà il file; `ETag` cambia solo con un'immagine nuova; il picco di memoria del processo resta sotto 150 MB (misurato con `ps -o rss=`).

### Passo 8 — Griglia e orologio Home

- `PUT /griglia`: valida 12 slot, 4 × 3, dimensioni `1x1`, `2x1`, `1x2`, `2x2`, nessuna sovrapposizione, nessun doppione dello stesso dato.
- Griglia non valida: si scarta tutta e si tiene quella di prima, con risposta `400`.
- `orologio_home` dentro `/config`; valori di riserva come in `FUNZIONI.md` §6.
- I due blocchi entrano nello stato WebSocket e nella fotografia su disco.

**Verifica:** test: griglia con slot sovrapposti rifiutata; griglia valida arriva al client; `seq` cresce.

### Passo 9 — Musica (spenta all'inizio)

- `lib/modulo_musica.dart`: elenco da `/srv/lumenos/musica/` all'avvio, `GET /musica/elenco`, `GET /musica/brano/{id}` con `Range` (206), `POST /musica/posizione` dal tablet.
- `musica.attiva = false` → `stato.musica = {"stato":"non_configurato"}` e le rotte rispondono `503`.
- Comandi del telefono (`play`, `pausa`, `brano`): il backend li inoltra al tablet via WebSocket. Il tablet li riceve solo dalla tappa del collegamento.

**Verifica:** con la musica spenta il servizio non tocca il disco; una richiesta `Range` di prova su un file piccolo risponde 206 con i byte giusti.

### Passo 10 — Token e associazione

- `segreto.txt` creato al primo avvio con permessi `600`.
- `GET /salute` libero; tutto il resto vuole `Authorization: Bearer <token>`, confronto a tempo costante.
- `POST /associa` libero solo nei primi 10 minuti, quando il token non esiste ancora.

**Verifica:** senza token `GET /stato` dà `401`; con il token dà `200`; un token sbagliato dà `401` e non rallenta il servizio.

### Passo 11 — Container (Docker)

- `backend/Dockerfile` a due stadi: `dart:stable` per compilare, `debian:13-slim` per eseguire; utente non privilegiato `lumenos`.
- `backend/compose.yaml` con `mem_limit: 512m`, `restart: unless-stopped`, volume `lumenos-dati:/srv/lumenos`, `healthcheck` su `/salute`.
- `--porta 8080`, `--config /srv/lumenos/config/config.json`, `--dati /srv/lumenos`.

**Verifica:** il container parte, `docker stats` mostra meno di 150 MB, `curl http://192.168.99.150:8080/salute` risponde dalla rete, dopo `docker restart` lo stato è lo stesso.

### Passo 12 — Prova d'insieme

- `dart analyze` pulito, test verdi, nessuna rete nei test (finti per Hue, Open-Meteo e disco temporaneo).
- Servizio avviato, `curl /salute`, `curl /stato`, un client WebSocket che riceve due stati.
- Misure: avvio sotto 1 s, `/stato` sotto 200 ms, RAM sotto 150 MB.
- Documenti allineati: `BACKEND.md`, `FUNZIONI.md`, `PIATTAFORMA.md`, `ROADMAP.md`.

## 4. Cosa non entra nella tappa 3

- `ClienteWebSocket` nel tablet: è la seconda metà della tappa 3, dopo che il backend risponde. Il tablet oggi resta con `ClienteFinto`.
- Telefono: tappa 4.
- Video di sfondo con `ffmpeg`: solo se serve davvero.
- HTTPS: in rete locale non serve; arriva con l'accesso da fuori.

## 5. Ordine e dipendenze

```
0 SDK e scheletro
└─ 1 stato e fotografia
   └─ 2 WebSocket e lettura
      ├─ 3 orologio
      ├─ 4 configurazione
      │  ├─ 5 meteo
      │  ├─ 6 luci
      │  ├─ 7 sfondo
      │  └─ 8 griglia e orologio Home
      ├─ 9 musica (spenta)
      └─ 10 token
         └─ 11 container
            └─ 12 prova d'insieme
```

I passi 3–9 si possono fare in qualsiasi ordine dopo il 2, perché ognuno tocca il suo modulo. Il 10 va prima dell'11: un container esposto in rete senza token non si mette online.

## 6. Passo dopo: il telefono fuori dalla Wi-Fi

Fuori casa il telefono deve arrivare al backend senza aprire porte sul router. Proposta da decidere quando ci si arriva:

1. **VPN punto-punto** (Tailscale o WireGuard): il telefono entra nella rete di casa, il backend resta chiuso verso internet. Meno rischio, più comodo.
2. **Tunnel HTTPS** (Cloudflare Tunnel) con accesso autenticato: nessuna app in più sul telefono, ma il traffico passa da un servizio esterno.

In entrambi i casi servono: HTTPS, token più lungo, limite ai tentativi di accesso. Non si fa in questa tappa.

## 7. Domande aperte

1. ~~Video di sfondo~~ → **deciso il 12 dicembre: solo immagine statica.**
2. ~~Container~~ → **deciso il 12 dicembre: Docker**, con `Dockerfile` e `compose.yaml`.
3. **Associazione:** il tablet riceve token e URL dal telefono. In questa tappa basta il file `/sdcard/lumenos.json`, il codice QR arriva con l'app del telefono.

## 8. Stato del lavoro

| Passo | Stato | Misura |
| --- | --- | --- |
| 0 | fatto | `dart analyze` pulito, `/salute` risponde |
| 1 | fatto | `seq` e stato restano dopo un riavvio |
| 2 | fatto | due stati sul WebSocket (uno al minuto) |
| 3 | fatto | un messaggio al minuto |
| 4 | fatto | `PUT /config` rotto → 400, campi non inviati restano |
| 5 | fatto | Pavia 4,8 °C, sereno, alba 07:52; errore → dati vecchi |
| 6 | fatto | finto bridge: 55 % → `bri 140`; senza bridge nessuna richiesta |
| 7 | fatto | 900 × 600 → 1280 × 800; stessa foto = `nuova:false`; `ETag` e `304` |
| 8 | fatto | griglia sovrapposta → 400; valida → versione 1 |
| 9 | fatto | `Range` 206 con i byte chiesti; comandi al tablet |
| 10 | fatto | senza token 401, con token 200, `segreto.txt` con permessi `600` |
| 11 | fatto | immagine 190 MB, container `healthy`, dati nel volume |
| 12 | fatto | `/stato` 1,5 ms, RAM 4,4 MB in container, 49 test verdi |

RAM del binario AOT misurata sul Mac: **12,6 MB**; nel container: **4,4 MB** con il limite a 512 MB. Immagine `lumenos:latest` da 190 MB, `docker compose up -d --build` la costruisce.

Resta fuori da questa tappa il `ClienteWebSocket` nel tablet: il tablet legge ancora `lib/dati_finti.dart`.

`--senza-token` esiste solo per le prove in locale: in rete il token si manda sempre.
