# Funzioni

I moduli vivono **tutti nel backend**. Il tablet e il telefono non calcolano nulla: leggono lo stato e mandano comandi.

## Dove sta cosa

| Modulo | Programma | Chi lo può comandare |
| --- | --- | --- |
| orologio | backend | nessuno, è di sola lettura |
| meteo | backend | tablet (solo "aggiorna ora") |
| luci | backend | tablet e telefono |
| aspetto (sfondo, luminosità, movimento) | backend | solo telefono |
| impostazioni (coordinate, bridge, nomi) | backend | solo telefono |
| musica | backend + tablet | telefono (comandi), tablet (posizione) |

## 1. Orologio

| Voce | Valore |
| --- | --- |
| Sorgente | ora di sistema della VM, sincronizzata con NTP |
| Fuso | `Europe/Rome`, impostato nel codice, non ereditato dal sistema (la VM resta in UTC) |
| Formato | 24 ore, `HH:mm`; data in italiano ("giovedì 11 dicembre") |
| Invio | allo scatto del minuto, poi ogni 60 s, a tutti i client collegati |
| Costo | nessuna rete |

Se l'ora della VM è sbagliata, gli altri due mostrano comunque l'ora di Roma.

## 2. Meteo

| Voce | Valore |
| --- | --- |
| Servizio | Open-Meteo, senza chiave |
| Endpoint | `https://api.open-meteo.com/v1/forecast` |
| Parametri | `latitude`, `longitude` da configurazione; `current=temperature_2m,weather_code,wind_speed_10m`; `daily=temperature_2m_min,temperature_2m_max`; `timezone=Europe/Rome`; `forecast_days=1` |
| Aggiornamento | ogni **12 minuti**, più uno all'avvio e su richiesta dal tablet |
| Cache | ultima risposta valida su disco; si serve anche se vecchia |
| Errore | si tengono i dati vecchi; nuovo tentativo dopo 2, poi 5, poi 15 minuti |
| Icone | `weather_code` WMO → 8 nomi fissi: `sereno`, `poco_nuvoloso`, `nuvoloso`, `nebbia`, `pioggia`, `rovesci`, `neve`, `temporale`. L'icona la disegna il tablet. |

Una sola richiesta in corso. Se il timer scatta durante una richiesta, si salta il giro.

## 3. Luci

| Voce | Valore |
| --- | --- |
| Sistema | Philips Hue, bridge locale |
| Accesso | API v1: `http://<ip>/api/<username>/...` |
| Rete | solo rete locale, nessun cloud, nessun account |
| Gruppo | un gruppo Hue creato a mano che contiene le tre luci; id in configurazione |
| Comandi | gruppo: on/off e `bri` 1–254. Luce singola: on/off e `bri` 1–254 |
| Luminosità unica | lo slider del gruppo scrive lo stesso `bri` su tutte e tre |
| Stato | letto ogni **10 secondi**, più dopo ogni comando |
| Risposta | stato inviato subito ai client dopo ogni comando, senza aspettare il bridge |
| Timeout | 2 secondi per richiesta |
| Coda | comandi falliti riprovati ogni 5 s, massimo 3 volte |

Conversione: `bri = round(1 + percentuale × 253 / 100)`. Se la percentuale è 0, si spegne la luce.

### Trovare il bridge (da fare una volta)

Alle misurazioni dell'11 dicembre **nessun bridge Hue era in rete**: `.3` e `.10` rispondono su HTTP ma sono pannelli di amministrazione, non bridge.

Procedura quando il bridge è acceso:

1. sul PC, `arp -an | grep -i '00:17:88'` (la MAC dei bridge Hue inizia così);
2. in alternativa, il backend prova ogni host della lista ARP su `GET /description.xml` e tiene quelli che rispondono con `<hue>...</hue>`;
3. si scrive l'IP trovato in `luci.bridge_ip` dal telefono;
4. si preme il tasto fisico del bridge e il telefono chiama `POST /api` con `{"devicetype":"lumenos"}`: la risposta contiene lo username da mettere in `luci.bridge_username`.

Consiglio di rete: prenotare anche il bridge nel router, così l'IP non cambia.

## 4. Aspetto dello schermo

| Voce | Valore | Chi |
| --- | --- | --- |
| Sfondo | PNG/JPEG, max 8 MB; il backend lo ritaglia 16:10, lo ridimensiona a 1280 × 800, lo sfoca e lo serve | telefono |
| Luminosità | 10–100 % | telefono |
| Attenuazione dopo | 30–600 secondi | telefono |
| Riduci movimento | on/off | telefono |

Il backend avvisa subito il tablet: `aspetto` aggiornato via WebSocket, con l'URL della nuova immagine e un numero di versione. Il tablet scarica l'immagine una volta e la tiene in cache locale. Se il telefono cambia due volte in fretta, vince l'ultima versione.

Il rapporto dello schermo del tablet è 16:10 (1280 × 800): nel telefono il ritaglio mostra già questa forma, così l'utente vede cosa vedrà davvero.

## 5. Musica (previsto, vuoto)

**Decisione definitiva: modo A.** La musica è locale nel backend, il suono esce dal tablet, il tablet legge il file via HTTP. Il backend è solo magazzino ed elenco. Niente MPD, niente Bluetooth, niente servizio di streaming, niente cloud.

Perché A: il backend non deve decodificare audio, il brano si salta a un punto esatto, e il tablet ha già le casse nella stanza. Il Wi-Fi misurato è 65 Mbps: un MP3 da 320 kbps occupa il 5 % della banda.

Conseguenze, vincolanti:

- lo stato della riproduzione vive **sul tablet**: brano, posizione, pausa. Il tablet manda la posizione al backend ogni 5 secondi con `POST /musica/posizione`, così il telefono la vede;
- se il tablet si chiude o si spegne, la musica si ferma. È accettato;
- i comandi del telefono sono `POST /musica/play`, `/musica/pausa`, `/musica/brano`; il backend li inoltra al tablet via WebSocket;
- il file si serve con `Range` (HTTP 206), così il salto a un punto non ricarica il brano;
- l'elenco si rigenera all'avvio del backend e quando cambia il contenuto della cartella.

| Voce | Valore |
| --- | --- |
| Libreria | `/srv/lumenos/musica/`, MP3 e FLAC, con `elenco.json` generato all'avvio. Sul disco dati della VM, non sul disco di sistema |
| Endpoint | `GET /musica/elenco`, `GET /musica/brano/{id}` (con `Range`) |
| Lettore | tablet, `just_audio` |
| Comandi | play, pausa, avanti, indietro, volume 0–100, scelta della scaletta |
| Stato | `stato.musica`: `brano`, `artista`, `in_riproduzione`, `posizione`, `durata` |

Nella tappa attuale il modulo esiste come cartella con il solo stato `non_configurato`. La configurazione ha solo `"musica": {"attiva": false}`.

I file li carica l'utente dal Mac con `rsync`, via SSH. Il tablet ASUS ha un jack da 3,5 mm: se le sue casse non bastano, si collega un altoparlante piccolo.

## 6. Configurazione

Percorso nella VM: **`/srv/lumenos/config/config.json`**. Scritto **solo** dal telefono attraverso il backend. Il backend lo legge all'avvio e dopo ogni scrittura.

```json
{
  "versione": 1,
  "orologio": { "fuso": "Europe/Rome" },
  "meteo": {
    "latitudine": 45.4642,
    "longitudine": 9.1900,
    "luogo": "Milano",
    "intervallo_minuti": 12
  },
  "luci": {
    "bridge_ip": "192.168.99.42",
    "bridge_username": "lumenos-app-key",
    "gruppo_id": "3",
    "gruppo_nome": "Dietro lo schermo",
    "luci": [
      { "id": "4", "nome": "Sinistra" },
      { "id": "5", "nome": "Centro" },
      { "id": "6", "nome": "Destra" }
    ],
    "intervallo_stato_secondi": 10
  },
  "aspetto": {
    "sfondo": "sfondo.png",
    "forma": "16:10",
    "versione_sfondo": 7,
    "luminosita_schermo": 70,
    "attenua_dopo_secondi": 120,
    "riduci_movimento": false
  },
  "musica": { "attiva": false },
  "rete": { "porta": 8080 }
}
```

`bridge_ip` e `bridge_username` qui sopra sono **esempi**: l'11 dicembre nessun bridge era in rete. Si sostituiscono con i valori veri trovati con la procedura descritta al modulo Luci.

Regole:

- file mancante o invalido: il backend parte con valori vuoti, i moduli risultano "non configurati", niente crash;
- scrittura atomica (file temporaneo + rename): telefono e tablet possono leggere mentre si scrive;
- i campi sconosciuti si ignorano, così un aggiornamento non rompe una configurazione vecchia;
- coordinate, IP e username del bridge stanno **solo** qui.

## API del backend

Base: `http://lumenos.local:8080` oppure `http://192.168.99.150:8080` (indirizzo prenotato nel router, vedi `PIATTAFORMA.md`). Autenticazione: intestazione `Authorization: Bearer <token>`. Il token nasce al primo avvio e sta in `/srv/lumenos/config/segreto.txt`.

### Lettura e comandi (tablet e telefono)

| Metodo e percorso | Uso |
| --- | --- |
| `GET /salute` | `{"app":"lumenos","versione":1}` senza token, per la scoperta |
| `GET /stato` | tutto lo stato: ora, meteo, luci, aspetto, musica |
| `GET /stato/aspetto` | solo aspetto, per il tablet |
| `GET /sfondo?v=<n>` | PNG sfocato 1280 × 800, con `ETag` = versione |
| `GET /stream` | WebSocket: il backend manda lo stato a ogni cambio |
| `POST /luci/gruppo` | `{"acceso": true, "luminosita": 40}` |
| `POST /luci/{id}` | come sopra, per una luce |
| `POST /meteo/aggiorna` | forza un aggiornamento |
| `GET /musica/elenco` | elenco dei brani con id, titolo, artista, durata |
| `GET /musica/brano/{id}` | file audio, con `Range` |
| `POST /musica/play`, `POST /musica/pausa`, `POST /musica/brano` | comandi del telefono, inoltrati al tablet |
| `POST /musica/posizione` | **solo tablet**: `{"id":"...","posizione":93,"in_riproduzione":true}` |

### Scrittura delle impostazioni (solo telefono)

| Metodo e percorso | Uso |
| --- | --- |
| `GET /config` | restituisce `config.json` |
| `PUT /config` | sostituisce la configurazione, dopo la validazione |
| `POST /sfondo` | immagine PNG/JPEG, max 8 MB; risposta con la nuova versione |
| `POST /prova` | comando di prova: accende e spegne una luce per verificare il bridge |
| `GET /dispositivi` | elenco dei client collegati: tipo, ultimo contatto |

Il telefono non parla mai direttamente con il tablet. Tutto passa dal backend.

### Messaggi WebSocket

Un solo tipo di messaggio, lo stato intero. Il client non fa richieste parziali.

```json
{
  "tipo": "stato",
  "seq": 1284,
  "ora": "22:41",
  "data": "giovedì 11 dicembre",
  "meteo": {
    "temperatura": 7.4, "min": 3.1, "max": 9.8, "vento": 6.2,
    "codice": 3, "icona": "poco_nuvoloso", "aggiornato": "22:30",
    "valido": true
  },
  "luci": {
    "acceso": true, "luminosita": 40, "stato": "ok",
    "singole": [
      { "id": "4", "nome": "Sinistra", "acceso": true, "luminosita": 40 },
      { "id": "5", "nome": "Centro", "acceso": true, "luminosita": 40 },
      { "id": "6", "nome": "Destra", "acceso": true, "luminosita": 40 }
    ]
  },
  "aspetto": {
    "versione_sfondo": 7, "luminosita": 70,
    "attenua_dopo": 120, "riduci_movimento": false
  },
  "musica": {
    "stato": "ok", "brano": "Aria", "artista": "Banda",
    "in_riproduzione": true, "posizione": 93, "durata": 241
  }
}
```

`seq` cresce di uno a ogni invio: il client scarta un messaggio con `seq` più basso di quello che ha già. Se la musica non è configurata, `stato.musica` è `{"stato": "non_configurato"}` e gli altri campi mancano.

## Primo collegamento del telefono

1. Alla prima accensione, senza `config/segreto.txt`, il backend è in **finestra di associazione** per 10 minuti.
2. Il telefono chiama `POST /associa` senza token.
3. Il backend genera il token, lo salva e lo restituisce una volta sola.
4. Il telefono lo salva e da quel momento lo usa in ogni richiesta.
5. Se il token si perde, si cancella `segreto.txt` nella VM e si riavvia il servizio.

Il tablet non si associa: riceve token e URL dal telefono quando si configura lo schermo, con il codice QR o il file `/sdcard/lumenos.json`, e li tiene in memoria locale.
