# Funzioni

I moduli vivono **tutti nel backend**. Il tablet e il telefono non calcolano nulla: leggono lo stato e mandano comandi.

## Dove sta cosa

| Modulo | Programma | Chi lo può comandare |
| --- | --- | --- |
| orologio | backend | nessuno, è di sola lettura |
| meteo | backend | tablet (solo "aggiorna ora") |
| luci | backend | tablet e telefono |
| aspetto (sfondo, luminosità, movimento) | tablet (file locale) e backend | solo telefono |
| griglia widget (disposizione, widget, dimensioni) | backend | solo telefono |
| orologio Home (dimensione, peso, colore, allineamento) | backend | solo telefono |
| impostazioni (coordinate, bridge, nomi) | backend | solo telefono |
| musica | backend + tablet | telefono (comandi), tablet (posizione) |
| videosorveglianza | backend + tablet | telefono e tablet (accensione), tablet (foto) |

## 1. Orologio

| Voce | Valore |
| --- | --- |
| Sorgente | ora di sistema della VM, sincronizzata con NTP |
| Fuso | `Europe/Rome`, impostato nel codice, non ereditato dal sistema (la VM resta in UTC) |
| Formato | 24 ore, `HH:mm`; data in italiano ("venerdì 11 dicembre"); anno opzionale, configurabile |
| Invio | allo scatto del minuto, poi ogni 60 s, a tutti i client collegati |
| Costo | nessuna rete |

Il formato della data include solo giorno della settimana e data (giorno mese). L'anno è opzionale e si attiva con `orologio.anno = true` nella configurazione.

Se l'ora della VM è sbagliata, gli altri due mostrano comunque l'ora di Roma.

## 2. Meteo

| Voce | Valore |
| --- | --- |
| Servizio | Open-Meteo, senza chiave |
| Endpoint | `https://api.open-meteo.com/v1/forecast` |
| Parametri | `latitude`, `longitude` da configurazione; `current=temperature_2m,apparent_temperature,relative_humidity_2m,precipitation,surface_pressure,weather_code,wind_speed_10m`; `daily=temperature_2m_min,temperature_2m_max,sunrise,sunset`; `timezone=Europe/Rome`; `forecast_days=1` |
| Aggiornamento | ogni **12 minuti**, più uno all'avvio e su richiesta dal tablet |
| Cache | ultima risposta valida su disco; si serve anche se vecchia |
| Errore | si tengono i dati vecchi; nuovo tentativo dopo 2, poi 5, poi 15 minuti |
| Stato non collegato | se il backend non risponde, il tablet lo scrive ("Backend non collegato", "bridge scollegato") e spegne i comandi. Non finge mai una connessione |
| Icone | `weather_code` WMO → 8 nomi fissi: `sereno`, `poco_nuvoloso`, `nuvoloso`, `nebbia`, `pioggia`, `rovesci`, `neve`, `temporale`. L'icona la disegna il tablet. |
| Dati per il dettaglio | percepita, umidità, pioggia in mm/h, pressione, alba e tramonto. Servono al pannello che si apre toccando il widget meteo. |
| Chi chiama | **Solo il backend.** Il tablet non parla con Open-Meteo: riceve i valori già pronti dal backend. Senza backend il tablet non chiede niente e mostra gli ultimi dati, dichiarandoli vecchi. |

Una sola richiesta in corso. Se il timer scatta durante una richiesta, si salta il giro.

## 3. Luci

| Voce | Valore |
| --- | --- |
| Sistema | Philips Hue, bridge locale |
| Accesso | API v1: `http://<ip>:<porta>/api/<username>/...` (porta di riserva 80, `luci.bridge_porta`) |
| Rete | solo rete locale, nessun cloud, nessun account |
| Gruppo | un gruppo Hue creato a mano che contiene le tre luci; id in configurazione |
| Comandi | gruppo: on/off e `bri` 1–254. Luce singola: on/off e `bri` 1–254 |
| Luminosità unica | lo slider del gruppo scrive lo stesso `bri` su tutte e tre |
| Stato | letto ogni **10 secondi**, più dopo ogni comando |
| Risposta | stato inviato subito ai client dopo ogni comando, senza aspettare il bridge |
| Timeout | 2 secondi per richiesta |
| Coda | comandi falliti riprovati ogni 5 s, massimo 3 volte |

Conversione: `bri = round(1 + percentuale × 253 / 100)`. Se la percentuale è 0, si spegne la luce.

### Dal tablet

Il tablet non parla con il bridge: `tablet/lib/collegamento/cliente_backend.dart` manda il comando al backend con `PUT /luci`. Il client in uso è `ClienteWebSocket`: stato dal WebSocket, comandi via HTTP. `ClienteFinto` resta per i test, che non usano la rete.

Il tablet legge indirizzo e token da `/sdcard/lumenos.json`, oppure dalle `--dart-define=LUMENOS_URL` e `--dart-define=LUMENOS_TOKEN` per le prove. Senza backend il tablet scrive "Backend non raggiungibile" e non finge niente.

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
| Sfondo | PNG/JPEG/MP4/WebM, max 8 MB; il backend lo converte in frame sfocati (una volta sola, cache per hash) | telefono |
| Luminosità | 10–100 % | telefono |
| Riduci movimento | on/off | telefono |

Il backend avvisa subito il tablet: `aspetto` aggiornato via WebSocket, con l'URL del frame e un numero di versione. Il tablet scarica il frame una volta e lo tiene in cache locale.

### Sfondo animato — varianti

Il telefono carica il file. Il backend lo converte in sequenza di frame sfocati. Il tablet fa cross-fade 600 ms tra un frame e l'altro.

| Variante | Descrizione | Note |
| --- | --- | --- |
| **Foto statica** | PNG/JPEG, un solo frame sfocato | Il backend salva `cache/sfondo_sfocato.png` con l'hash del sorgente |
| **Video loop** | MP4/WebM, 3-10 secondi, bassa risoluzione | Il backend decodifica frame per frame, sfocà ogni frame, serve in sequenza con `ETag` = versione + numero frame. Frame serviti a 3 fps |
| **Gradiente animato** | Il backend genera un gradiente (colore A → B → A, transizione 600 ms) e crea una sequenza di frame sfocati | Il backend fissa il ciclo: es. 12 frame per ciclo, loop continuo |
| **Sequenza foto** | Il telefono carica 4-8 foto della stessa scena | Il backend sfocà ogni foto e le gira in loop |

### Regole comuni sfondo animato

- Il tablet **non calcola** sfocatura: riceve frame già sfocati, isolati in `RepaintBoundary`.
- Il tablet sfoca **solo i pannelli** e **solo da fermo**: `BackdropFilter` sigma 6 dentro `Vetro` (3,6 sui controlli piccoli), spento mentre lo schermo si muove. Il centro di controllo non sfoca mai. Nessun `ImageFiltered`, nessun `saveLayer` grande.
- Un frame è **1280 × 800**, mostrato con `BoxFit.cover`.
- Una sola immagine in memoria per volta.
- Se il telefono cambia sfondo due volte in fretta, vince la versione più recente.
- Il tablet riceve la versione nuova e fa cross-fade 600 ms con `easeInOut`.

Il rapporto dello schermo del tablet è 16:10 (1280 × 800): nel telefono il ritaglio mostra già questa forma, così l'utente vede cosa vedrà davvero.

## 5. Griglia widget

La griglia è 12 slot (4 colonne × 3 righe), configurata dal telefono e memorizzata nel backend. Il tablet riceve la disposizione via WebSocket e la disegna.

| Voce | Valore |
| --- | --- |
| Totale slot | 12 (4 × 3) |
| Dimensione slot | 296 × 224 dp |
| Widget | Predefiniti: orario, meteo, luci, musica, data, temperatura, titolo, vuoto |
| Dimensioni widget | 1×1, 2×1, 1×2, 2×2 (slot occupati) |
| Posizionamento | Dal telefono: quale widget in quale slot, con quale dimensione |
| Salvataggio | Nel backend, in `config/config.json` sotto `griglia` |
| Trasmissione al tablet | Via WebSocket, messaggio `griglia` con versione |
| Riconversione | All'avvio del backend legge la config e serve al tablet |

Il telefono mostra un "mini schermo" con la griglia: trascina i widget, li aggiunge, li rimuove, li ridimensiona. Quando salva, il backend riceve la disposizione e la applica al tablet senza riavvio.

Il tablet si limita a disegnare: non aggiunge, rimuove o sposta widget. Non ha accesso alla griglia.

La griglia si modifica dal tablet con una pressione lunga su un punto vuoto: si trascina per spostare e si cambia misura. Le scelte vivono in memoria finché non c'è il backend.

Regole della griglia: 4 colonne × 3 righe da 270 × 194,67 dp. Un widget occupa **1, 2 o 4 tile** (1×1, 2×1, 1×2, 2×2) e non esistono mezze tile. Nella stessa pagina non si mettono due widget che mostrano lo stesso dato: il meteo e la temperatura insieme erano un doppione, e la temperatura non si usa più.

Un widget 2×2 occupa due colonne e due righe: può partire solo dagli slot 1, 2, 5 o 6. Un 2×1 non parte dall'ultima colonna (slot 4, 8, 12) e un 1×2 non parte dall'ultima riga (slot 9–12). Il backend rifiuta una griglia con slot sovrapposti, widget sconosciuti o widget ripetuti, con `400`, e tiene quella di prima.

### Widget predefiniti

| Widget | Contenuto | Dimensioni minime |
| --- | --- | --- |
| orario | ora + data + luogo | 1×1 (ma preferibilmente 2×1 o più per visibilità) |
| meteo | icona + temperatura + condizione + min/max + vento | 1×2 o 2×2 |
| luci | interruttore del gruppo + barra + tre pallini del colore. Le tre luci separate, ognuna con il suo colore, si aprono toccando il widget | 2×2 |
| musica | icona + stato + comandi | 1×2 |
| data | giorno, mese, anno (opzionale) | 1×1 |
| temperatura | valore grande | 1×1 o 2×1 |
| titolo | testo libero configurato | 1×1 o 2×1 |
| vuoto | spazio vuoto, solo per layout | 1×1 |

## 6. Orologio Home

L'orologio della Home è personalizzabile. Oggi la scelta si fa sul tablet e vive in memoria; con il backend si salva in `config.json` e arriva anche dal telefono.

| Voce | Valore | Note |
| --- | --- | --- |
| Formato | `orizzontale`, `verticale`, `inLinea`, `esteso`, `analogico` | Default: orizzontale |
| Dimensione | 64–176 dp (default 176) | Nell'analogico è metà del diametro del quadrante |
| Peso font | 200, 300, 400 (default 200) | Il 400 solo se il 300 è troppo sottile |
| Carattere | vuoto = carattere dello schermo, oppure `Inter`, `Manrope`, `Sora`, `Space Grotesk`, `DM Sans`, `Bebas Neue`, `Playfair`, `JetBrains Mono` | Vale solo per l'orologio |
| Ore | 24 (default) o 12 con AM/PM | Solo per i formati numerici |
| Colore | bianco (default), ambra, blu, menta, rosa | Saturazione ≤ 25 % |
| Posizione | centro in dp, default 640 × 300; si sposta trascinando in modifica | Resta fra 320–960 e 180–640 |
| Ingrandimento | 0,6–2 (default 1) | Si tira l'angolo in basso a destra |
| Allineamento | centro, sinistra | Default: centro |
| Data | giorno + mese, con anno opzionale | Attivo con `orologio.anno = true` |

Il formato analogico non ha bisogno di nessun dato in più: le lancette si calcolano dall'ora che il tablet riceve già. Il quadrante è disegnato con un `CustomPainter`: solo contorno, tacche e lancette, senza vetro e senza sfocatura.

L'orologio è al centro della Home, con il meteo in basso a destra, scritto sullo sfondo senza pannello. Non ha slot: è una pagina dedicata.

## 7. Musica (microbase backend)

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
| Libreria | `/srv/lumenos/musica/`, MP3, FLAC, M4A, OGG e WAV, letta all'avvio e quando la cartella cambia. Sul disco dati, non sul disco di sistema |
| Titolo e artista | Dal nome del file: `Banda - Aria.mp3` → artista `Banda`, titolo `Aria`. Il backend non legge i tag e non decodifica audio: la durata vale 0 finché non arriva dal tablet |
| Endpoint | `GET /musica/elenco`, `GET /musica/brano/{id}` (con `Range`) |
| Lettore | tablet, `just_audio` (tappa 8, non ancora sul tablet) |
| Backend | `GET /musica/elenco`, `GET /musica/brano/<id>` (Range), `POST /musica/play|pausa|brano`, `POST /musica/posizione` |
| Comandi | play, pausa, avanti, indietro, volume 0–100, scelta della scaletta |
| Stato | `stato.musica`: `brano`, `artista`, `in_riproduzione`, `posizione`, `durata` |

Il modulo esiste e serve la sua `stato.musica` (`ok` con brano in corso, `non_configurato` se `musica.attiva` è falsa).

I file li carica l'utente dal Mac con `rsync`, via SSH. Il tablet ASUS ha un jack da 3,5 mm: se le sue casse non bastano, si collega un altoparlante piccolo.

## 7b. Videosorveglianza (base)

**Decisione: foto singole, niente video continuo.** La fotocamera è sul tablet (frontale, ASUS P00C), il backend è solo magazzino e controllo. Il tablet scatta una foto JPEG alla volta e la manda al backend; il backend ne tiene **una sola**, `videosorveglianza/ultimo_frame.jpg`, sovrascritta a ogni scatto. Niente archivio, niente streaming, niente librerie nuove: la foto arriva dal canale nativo `com.lumenos.screen/videosorveglianza` in `MainActivity.kt` (Camera2, API 24 già presente).

| Voce | Valore |
| --- | --- |
| Configurazione | `videosorveglianza.attiva` in `config.json` (riserva: `false`) è **solo lo stato di avvio**. Il pacchetto parte con `attiva: true`; da lì si accende e si spegne **dalla pagina del tablet** (privacy), mai dal file |
| Accensione | `PUT /videosorveglianza/stato` con `{attiva, in_attesa}`; il tablet la chiede solo dopo aver ottenuto il permesso `CAMERA` sul tablet. Da spenta, foto e movimento danno `503` |
| Test fotocamera | pulsante «Test fotocamera» nella pagina: scatta una foto e la mostra in anteprima; se la sorveglianza è accesa la manda anche al backend, da spenta resta solo sul tablet |
| Foto | `POST /videosorveglianza/frame` (JPEG, max 2 MB): `200` se salvata, `400` se non è JPEG, `413` se troppo grande, `503` se spenta |
| Ultimo frame | `GET /videosorveglianza/frame` (JPEG, `no-store`); `404` se non c'è ancora una foto |
| Stato HTTP | `GET /videosorveglianza/stato`: `{stato, in_attesa, ultimo_frame, frame_totali, movimenti}` |
| Movimento | il tablet confronta due foto consecutive (differenza media dei byte campionati) e segnala con `POST /videosorveglianza/movimento`; il backend conta e aggiorna lo stato, il telefono legge tutto da lì |
| Stato WebSocket | `stato.videosorveglianza` come sopra; se il tablet riceve `spenta`, non manda foto |
| Schermata tablet | tile «Videosorveglianza» nella tendina delle app, a tutto schermo come Meteo e Bridge: anteprima dell'ultimo frame dal backend, stato testuale, pulsante Accendi/Spegni |
| Permesso | `android.permission.CAMERA` nel manifest; la finestra di sistema si mostra solo quando si accende dalla schermata. Se negato, niente forza: resta spenta |

Limiti noti della base: il confronto per il movimento è volutamente semplice (byte JPEG campionati, non analisi dell'immagine) e la cadenza è decisa dalla schermata (uno scatto all'accensione, poi controllo ogni 10 s dell'anteprima). Il salvataggio periodico in attesa di movimento è il passo successivo, da decidere con la misura sul tablet vero.

## 8. Configurazione

Percorso nella VM: **`/srv/lumenos/config/config.json`**. Scritto **solo** dal telefono attraverso il backend. Il backend lo legge all'avvio e dopo ogni scrittura.

```json
{
  "versione": 1,
  "orologio": {
    "fuso": "Europe/Rome",
    "anno": false,
    "dimensione_home": 176,
    "peso_home": 200,
    "colore_home": "#F2F4F6",
    "allineamento_home": "centro"
  },
  "meteo": {
    "latitudine": 45.1847,
    "longitudine": 9.1582,
    "luogo": "Pavia",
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
    "riduci_movimento": false
  },
  "griglia": {
    "versione": 1,
    "slot": [
      { "slot": 1, "widget": "orario", "dimensione": "2x1", "ordine": 1 },
      { "slot": 3, "widget": "luci", "dimensione": "2x2", "ordine": 2 },
      { "slot": 5, "widget": "meteo", "dimensione": "1x2", "ordine": 3 }
    ]
  },
  "musica": { "attiva": false },
  "videosorveglianza": { "attiva": false },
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

Base: `http://lumenos.local:8080` oppure `http://192.168.99.150:8080` (indirizzo prenotato nel router, vedere `PIATTAFORMA.md`). Autenticazione: intestazione `Authorization: Bearer <token>`. Il token nasce al primo avvio e sta in `/srv/lumenos/config/segreto.txt`.

### Lettura e comandi (tablet e telefono)

| Metodo e percorso | Uso |
| --- | --- |
| `GET /salute` | `{\"app\":\"lumenos\",\"versione\":1}` senza token, per la scoperta |
| `GET /stato` | tutto lo stato: ora, meteo, luci, aspetto, griglia, orologio Home, musica, videosorveglianza |
| `GET /stato/aspetto` | solo aspetto, per il tablet |
| `GET /stato/griglia` | solo griglia, per il tablet |
| `GET /stato/orologio_home` | solo orologio Home, per il tablet |
| `GET /sfondo?v=<n>` | PNG sfocato 1280 × 800, con `ETag` = versione |
| `GET /stream` | WebSocket: il backend manda lo stato a ogni cambio |
| `POST /luci/gruppo` | `{\"acceso\": true, \"luminosita\": 40}` |
| `POST /luci/{id}` | come sopra, per una luce |
| `POST /meteo/aggiorna` | forza un aggiornamento |
| `GET /musica/elenco` | elenco dei brani con id, titolo, artista, durata |
| `GET /musica/brano/{id}` | file audio, con `Range` |
| `POST /musica/play`, `POST /musica/pausa`, `POST /musica/brano` | comandi del telefono, inoltrati al tablet |
| `POST /musica/posizione` | **solo tablet**: `{\"id\":\"...\",\"posizione\":93,\"in_riproduzione\":true}` |
| `GET /videosorveglianza/stato` | stato sorveglianza: `stato`, `in_attesa`, `ultimo_frame`, `frame_totali`, `movimenti` |
| `GET /videosorveglianza/frame` | ultimo JPEG dal tablet, `404` se non c'è ancora |
| `POST /videosorveglianza/frame` | **solo tablet**: foto JPEG (max 2 MB); `503` se spenta |
| `PUT /videosorveglianza/stato` | accende o spegne: `{attiva, in_attesa}` |
| `POST /videosorveglianza/movimento` | **solo tablet**: segnala un movimento rilevato |
| `POST /luci/prova` | prova del bridge: rilegge la mappa, comanda le luci **una alla volta** (mai sul gruppo Hue) e le riporta com'erano; `200` con la sezione `luci` salvata, `503` se il bridge non risponde |

### Scrittura delle impostazioni (solo telefono)

| Metodo e percorso | Uso |
| --- | --- |
| `GET /config` | restituisce `config.json` |
| `PUT /config` | sostituisce la configurazione, dopo la validazione |
| `POST /sfondo` | immagine/video PNG/JPEG/MP4/WebM, max 8 MB; risposta con la nuova versione |
| `POST /prova` | comando di prova: accende e spegne una luce per verificare il bridge |
| `PUT /griglia` | sostituisce la disposizione della griglia (widget, slot, dimensioni) |

Il telefono non parla mai direttamente con il tablet. Tutto passa dal backend.

### Messaggi WebSocket

Un solo tipo di messaggio, lo stato intero. Il client non fa richieste parziali.

```json
{
  "tipo": "stato",
  "seq": 1284,
  "griglia": { "versione": 1, "slot": [ ... ] },
  "orologio_home": {
    "dimensione": 176,
    "peso": 200,
    "colore": "#F2F4F6",
    "allineamento": "centro"
  },
  "ora": "22:41",
  "data": "venerdì 11 dicembre",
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
    "riduci_movimento": false
  },
  "musica": {
    "stato": "ok", "brano": "Aria", "artista": "Banda",
    "in_riproduzione": true, "posizione": 93, "durata": 241
  }
}
```

`seq` cresce di uno a ogni invio: il client scarta un messaggio con `seq` più basso di quello che ha già. Se la musica non è configurata, `stato.musica` è `{\"stato\": \"non_configurato\"}` e gli altri campi mancano.

### Messaggio griglia (solo quando cambia)

```json
{ "tipo": "griglia", "versione": 2, "slot": [ ... ] }
```

Il tablet riceve il messaggio e ridisegna la griglia senza riavvio.

## Primo collegamento del telefono

1. Alla prima accensione, senza `config/segreto.txt`, il backend è in **finestra di associazione** per 10 minuti.
2. Il telefono chiama `POST /associa` senza token.
3. Il backend genera il token, lo salva e lo restituisce una volta sola.
4. Il telefono lo salva e da quel momento lo usa in ogni richiesta.
5. Se il token si perde, si cancella `segreto.txt` nella VM e si riavvia il servizio.

Il tablet non si associa: riceve token e URL dal telefono quando si configura lo schermo, con il codice QR o il file `/sdcard/lumenos.json`, e li tiene in memoria locale.
