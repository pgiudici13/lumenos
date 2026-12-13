# Backend

Il backend è un programma **Dart 3** che gira in un **container Linux da 512 MB** su un mini PC. Non ha interfaccia: aspetta richieste HTTP, tiene aperto un WebSocket e lavora con timer. Il processo deve stare sotto **150 MB** di RAM: le regole che ne seguono sono in `PIANO-BACKEND.md`.

## Framework: `shelf`

| Voce | Valore |
| --- | --- |
| Linguaggio | Dart 3, compilato AOT con `dart compile exe` |
| Server HTTP | `shelf` + `shelf_router` |
| WebSocket | `shelf_web_socket` |
| Client HTTP (Hue, Open-Meteo) | `http` |
| Immagini | `image` |
| Argomenti | `args` |
| Binario | file unico da circa 10 MB, nessun runtime da installare |

Perché questa scelta e non un'altra:

- **un solo linguaggio** per backend, tablet e telefono: i modelli dei dati si copiano senza riscriverli;
- **un solo thread**: tutte le modifiche allo stato sono in fila per costruzione, quindi non servono lock né code;
- **niente dipendenze da aggiornare**: un binario statico non si rompe perché un pacchetto npm ha cambiato versione;
- **avvio sotto un secondo e 40–80 MB di RAM**: non è un requisito della VM, ma un servizio che non si guasta.

Le alternative, per completezza: Node + Fastify ha più librerie pronte; Go dà il binario più leggero; Python + FastAPI è comodo per le prove ma pesante da tenere acceso per anni. Nessuna di queste ragioni batte l'avere un linguaggio solo.

## Struttura

```
backend/
├── bin/lumenos.dart
├── lib/server.dart          # pipeline shelf: token, rotte, WebSocket
├── lib/stato.dart           # modello immutabile e seq
├── lib/config.dart          # lettura, validazione, scrittura atomica
├── lib/modulo_orologio.dart
├── lib/modulo_meteo.dart
├── lib/modulo_luci.dart
├── lib/modulo_aspetto.dart
├── lib/modulo_musica.dart
└── test/
```

## Regole di costruzione

1. **Stato in memoria, fotografia su disco.** A ogni cambio lo stato intero va in `cache/stato.json`. Dopo un riavvio il tablet riceve subito gli ultimi dati, senza aspettare meteo e Hue.
2. **Un timer per modulo.** Orologio allo scatto del minuto, meteo ogni 12 minuti, luci ogni 10 secondi. Nessun polling sotto i 5 secondi.
3. **Errori isolati.** Se Hue non risponde, il meteo continua e il servizio non cade. Ogni modulo ha il suo stato: `ok`, `errore`, `non_configurato`.
4. **WebSocket a senso unico.** Il backend manda lo stato; i client mandano comandi via HTTP. Un client lento viene saltato se resta indietro di 8 messaggi.
5. **Token.** `GET /salute` è libero, tutto il resto vuole `Authorization: Bearer <token>`. Il confronto è a tempo costante. Il token nasce al primo avvio in `config/segreto.txt` con permessi `600`.
6. **Immagini e sfondo.** Il backend decodifica, ritaglia 16:10, riduce a 1280 × 800, applica velo e sfocatura, e salva `cache/sfondo_sfocato.png` con l'hash del sorgente nel nome. Se l'hash non cambia, non rifà niente. Per lo sfondo animato (video, gradiente, sequenza foto), decodifica il file, sfocà ogni frame, e serve la sequenza al tablet con versione. Il tablet fa cross-fade tra i frame.
7. **Scrittura atomica.** `config.json` si scrive su file temporaneo e poi si rinomina: chi legge non vede mai un file a metà.
8. **Log su stdout**, li prende journald. Livello info tranne quando si cerca un guasto.

## API

Le rotte, i messaggi e il file di configurazione sono in `FUNZIONI.md`. In sintesi:

| Gruppo | Rotte |
| --- | --- |
| Salute e scoperta | `GET /salute` |
| Lettura | `GET /stato`, `GET /stato/aspetto`, `GET /stato/griglia`, `GET /stato/orologio_home`, `GET /sfondo`, `GET /stream`, `GET /musica/elenco`, `GET /musica/brano/<id>` |
| Luci | `POST /luci/gruppo`, `POST /luci/{id}`, `POST /prova` |
| Meteo | `POST /meteo/aggiorna` |
| Impostazioni | `GET /config`, `PUT /config`, `PUT /luci/bridge`, `POST /sfondo` |
| Griglia | `PUT /griglia` (solo telefono) |
| Musica | `GET /musica/elenco`, `GET /musica/brano/{id}`, `POST /musica/play`, `POST /musica/pausa`, `POST /musica/brano`, `POST /musica/posizione` |
| Associazione | `POST /associa` |

`POST /musica/posizione` è l'unica rotta scritta dal tablet: è l'unico che sa a che punto è arrivato il brano.

## Dove stanno i dati

| Percorso | Contenuto |
| --- | --- |
| `/opt/lumenos/lumenos` | eseguibile |
| `/srv/lumenos/config/config.json` | configurazione, scritta solo dal telefono |
| `/srv/lumenos/config/segreto.txt` | token dei client |
| `/srv/lumenos/config/sfondo.png` | immagine originale |
| `/srv/lumenos/config/sfondo.mp4` | video loop originale (opzionale) |
| `/srv/lumenos/cache/sfondo_sfocato.png` | 1280 × 800, pronta per il tablet |
| `/srv/lumenos/cache/sfondo_frames/` | sequenza frame sfocati per animazione (opzionale) |
| `/srv/lumenos/cache/stato.json` | ultima fotografia dello stato |
| `/srv/lumenos/musica/` | file audio |

`/srv/lumenos` è il disco dati della VM: così gli snapshot del sistema restano piccoli e la musica non si perde a un ripristino.

## Compilare e aggiornare

Con Docker, dal Mac o direttamente sul mini PC:

```bash
cd backend
dart pub get
dart analyze
dart test

# container per la macchina dell'altra architettura (compila dentro l'immagine)
docker compose up -d --build
```

Il `Dockerfile` compila con `dart compile exe` dentro l'immagine: nessun cross-compile a mano. Per una prova locale senza container: `dart run bin/lumenos.dart --config config/config.esempio.json --porta 8080`. Su questo Mac l'SDK Dart è in `/tmp/flutter-sdk/flutter/bin`.

## Cosa non fa il backend

- non disegna e non ha pagine web;
- non decodifica audio;
- non parla con il tablet se non per servire dati;
- non accetta impostazioni da nessuno tranne il telefono;
- non calcola sfocatura sul tablet: la fa una volta sola per frame e salva i frame sfocati.
