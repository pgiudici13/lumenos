# API del backend LumenOS

Quello che l'app del telefono usa per parlare con il backend. Il backend gira
in un container Docker sul mini PC. In rete locale risponde a
`http://192.168.99.150:8080` (o `http://lumenos.local:8080` se mDNS funziona).

Per le prove sul Mac di sviluppo il backend è raggiungibile al suo indirizzo
Wi-Fi, per esempio `http://192.168.99.138:8080`.

## 1. Regole di base

| Voce | Valore |
| --- | --- |
| Formato | JSON, `content-type: application/json` |
| Autenticazione | `Authorization: Bearer <token>` su tutte le rotte, tranne due |
| Rotte libere | `GET /salute`, `POST /associa` |
| Token | nasce al primo avvio in `/srv/lumenos/config/segreto.txt`, permessi `600` |
| Errori | `{ "errore": "testo" }` con lo stato HTTP giusto |
| WebSocket | `ws://<host>:8080/ws` (alias `/stream`), stessa intestazione del token |

### Primo collegamento

1. Il backend è acceso. Nei primi **10 minuti** dopo l'avvio `POST /associa`
   risponde anche senza token.
2. Il telefono chiama `POST /associa` e riceve `{"token":"..."}` una volta sola.
3. Il telefono salva il token e lo manda in ogni richiesta.
4. Dopo i 10 minuti `POST /associa` risponde `403`: si riavvia il servizio per
   riaprire la finestra.

Il tablet non si associa: riceve indirizzo e token dal telefono nel file
`/sdcard/lumenos.json`.

## 2. Scoperta e salute

### `GET /salute`

Nessun token. Serve a capire se un indirizzo è LumenOS.

```json
{ "app": "lumenos", "versione": 1 }
```

## 3. Stato

### `GET /stato`

Tutto lo stato in una risposta. Stessi campi del messaggio WebSocket, senza
`tipo`.

```json
{
  "seq": 42,
  "ora": "17:35",
  "data": "sabato 12 dicembre",
  "meteo": {
    "stato": "ok", "valido": true, "luogo": "Pavia",
    "temperatura": 4.8, "percepita": 1.9, "umidita": 75,
    "pioggia": 0.0, "pressione": 1007.5, "vento": 6.1,
    "min": -1.3, "max": 7.5, "codice": 0, "icona": "sereno",
    "alba": "07:52", "tramonto": "16:41", "aggiornato": "17:21"
  },
  "luci": {
    "acceso": true, "luminosita": 55, "stato": "ok",
    "singole": [
      { "id": "4", "nome": "Sinistra", "acceso": true, "luminosita": 55, "colore": "verde" }
    ]
  },
  "aspetto": { "versione_sfondo": 1, "luminosita": 70, "riduci_movimento": false },
  "griglia": { "versione": 1, "slot": [ { "slot": 1, "widget": "orario", "dimensione": "2x1", "ordine": 1 } ] },
  "orologio_home": { "dimensione": 176, "peso": 200, "colore": "#F2F4F6", "allineamento": "centro" },
  "musica": { "stato": "non_configurato" }
}
```

| Valore | Significato |
| --- | --- |
| `meteo.stato` | `ok`, `errore`, `non_configurato` |
| `luci.stato` | `ok`, `errore`, `non_configurato` |
| `icone` | `sereno`, `poco_nuvoloso`, `nuvoloso`, `nebbia`, `pioggia`, `rovesci`, `neve`, `temporale` |
| `colore` della luce | `caldo`, `bianco`, `arancio`, `blu`, `rosa`, `verde` |
| `musica.stato` | `ok`, `non_configurato` |

Rotte di sola lettura: `GET /stato/aspetto`, `GET /stato/griglia`,
`GET /stato/orologio_home`.

### `GET /config`

La configurazione intera, come sta su disco. Utile per la scheda Impostazioni.

### `PUT /config`

Sostituisce i campi inviati. I campi che non mandi restano. Un campo con il
tipo sbagliato usa il suo valore di riserva; un corpo che non è JSON dà `400`.

```json
{
  "meteo": { "latitudine": 45.1847, "longitudine": 9.1582, "luogo": "Pavia" },
  "orologio": { "anno": true },
  "aspetto": { "luminosita_schermo": 80 }
}
```

Risposta: la configurazione aggiornata.

### `PUT /griglia`

Sostituisce la disposizione dei widget. Il backend controlla e mette la
versione.

```json
{ "slot": [
  { "slot": 1, "widget": "orario", "dimensione": "2x1" },
  { "slot": 3, "widget": "luci", "dimensione": "2x2" }
] }
```

Regole: 4 colonne × 3 righe, dimensioni `1x1`, `2x1`, `1x2`, `2x2`, widget
`orario`, `meteo`, `luci`, `musica`, `data`, `temperatura`, `titolo`, `vuoto`.
Un widget 2×2 parte solo dagli slot 1, 2, 5 o 6. Griglia con sovrapposizioni,
widget ripetuti o fuori griglia: `400`, e resta quella di prima.

## 4. Luci

Il telefono non parla mai con il bridge Hue.

### `PUT /luci/bridge`

Indirizzo e nome utente del bridge, scritti dal tablet o dal telefono. Scrive
**solo** la sezione `luci`: meteo, orologio, aspetto e griglia restano come
sono. Dopo il salvataggio il backend rilegge lo stato dal bridge.

```json
{ "ip": "192.168.1.50", "porta": 80, "username": "nomeutente",
  "gruppo_id": "3", "gruppo_nome": "Soggiorno" }
```

`ip` e `username` sono obbligatori: senza, `400`. `porta` va da 1 a 65535.
Risposta: `{"ok": true, "luci": {…}}`.

### `POST /luci/gruppo`

```json
{ "acceso": true, "luminosita": 40 }
```

`luminosita` è 0–100 %. `0` spegne. Il backend traduce in `bri` 1–254.

### `POST /luci/{id}`

Come sopra, per una luce sola. L'id è quello in `config.luci.luci`.

### `POST /prova`

Accende e spegne il gruppo per verificare il bridge. Risposta: lo stato delle
luci, o `503` se il bridge non è configurato.

## 5. Meteo

### `POST /meteo/aggiorna`

Forza una richiesta a Open-Meteo. Risposta: `meteo` aggiornato.

## 6. Sfondo

### `POST /sfondo`

Corpo: i byte dell'immagine (PNG o JPEG), massimo 8 MB, `content-type:
image/png` o `image/jpeg`. Il backend ritaglia 16:10, riduce a 1280 × 800,
sfoca e scurisce una volta sola.

```json
{ "versione_sfondo": 2, "hash": "0f3c...", "nuova": true }
```

La stessa immagine non viene rifatta: risponde `"nuova": false` con la stessa
versione.

### `GET /sfondo?v=<n>`

PNG 1280 × 800 pronto per il tablet. `ETag` = versione. Con
`If-None-Match` uguale risponde `304`.

## 7. Musica

Spenta finché `musica.attiva` è `false`: in quel caso le rotte rispondono
`503`.

| Rotta | Uso |
| --- | --- |
| `GET /musica/elenco` | `{ "attiva": true, "brani": [ { "id", "titolo", "artista", "durata" } ] }` |
| `GET /musica/brano/{id}` | file audio, con `Range` (206) |
| `POST /musica/play` | manda `play` al tablet |
| `POST /musica/pausa` | manda `pausa` al tablet |
| `POST /musica/brano` | `{ "id": "..." }`, manda il brano al tablet |
| `POST /musica/posizione` | solo tablet: `{ "id", "posizione", "in_riproduzione" }` |

Titolo e artista vengono dal nome del file (`Banda - Aria.mp3` → `Aria` /
`Banda`). La durata è 0 finché non arriva dal tablet.

## 8. WebSocket

`ws://<host>:8080/ws` con `Authorization: Bearer <token>`.

Alla connessione arriva subito lo stato intero:

```json
{ "tipo": "stato", "seq": 42, "ora": "17:35", "...": "..." }
```

Poi un messaggio a ogni cambio. `seq` cresce di uno: un client scarta un
messaggio con `seq` più basso di quello che ha già. I comandi della musica
arrivano come messaggi separati:

```json
{ "tipo": "comando_musica", "azione": "play" }
```

`azione` può essere `play`, `pausa`, `brano` (con `id`).

## 9. Esempi con curl

```bash
BASE=http://192.168.99.150:8080
TOKEN=...   # da /srv/lumenos/config/segreto.txt

curl $BASE/salute
curl -H "Authorization: Bearer $TOKEN" $BASE/stato
curl -X PUT -H "Authorization: Bearer $TOKEN" -H 'content-type: application/json' \
  -d '{"acceso":true,"luminosita":40}' $BASE/luci/gruppo
curl -X POST -H "Authorization: Bearer $TOKEN" --data-binary @foto.jpg $BASE/sfondo
```

## 10. Cosa manca

- HTTPS e accesso da fuori casa: passo dopo, con un tunnel o una VPN.
- `GET /dispositivi`: elenco dei client collegati, non ancora scritto (rimosso dalla tabella: la rotta non esiste ancora).
- Associazione con codice QR: il telefono oggi manda indirizzo e token al
  tablet con il file `/sdcard/lumenos.json`.
