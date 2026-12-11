# App del telefono

App Flutter per Android. È l'unico modo per cambiare LumenOS. Non ha la grafica del tablet: ha liste, cursori semplici, griglia di configurazione widget e anteprima sfondo.

## Telefono di riferimento

| Voce | Valore |\n| --- | --- |\n| Modello | Samsung Galaxy S26 |\n| Android | 16, One UI 8.5 |\n| Schermo | 6,3\", 1080 × 2340, 120 Hz |\n| Audio | stereo, nessun jack da 3,5 mm |\n| Rete | Wi-Fi 7, Bluetooth 5.4 |

Conseguenze:

- `minSdkVersion 26` per questa app: non deve girare su Android vecchi, quindi si possono usare API moderne senza compromessi;
- l'app è in verticale, a tutta larghezza, con testo da 16 sp e aree di tocco da 48;
- i cursori devono essere grandi (altezza 48) e i valori si vedono sempre accanto al cursore.

Tutto passa dal backend. Il telefono non parla con il tablet, non parla con Hue e non parla con Open-Meteo.

## Cosa può fare

1. **Vedere lo stato in tempo reale**
   - ora, meteo, stato delle tre luci, sfondo attivo, griglia widget;
   - aggiornamento continuo via WebSocket mentre l'app è aperta;
   - gli stessi dati del tablet: nessuna differenza.

2. **Luci**
   - interruttore per tutte e tre, luminosità unica 0–100 %;
   - tre righe singole con interruttore e cursore;
   - pulsante \"prova\": accende e spegne una luce per verificare il bridge.

3. **Aspetto del tablet**
   - sfondo: scelta dalla galleria, varianti: foto statica (PNG/JPEG), video loop (MP4/WebM), sequenza foto (4-8 foto). Il telefono carica il file, il backend lo converte in frame sfocati;
   - anteprima del sfondo: il telefono mostra un'anteprima già sfocata e scura (simula il risultato sul tablet);
   - luminosità dello schermo 10–100 %;
   - attenuazione dopo 30–600 secondi;
   - \"riduci movimento\" on/off.

4. **Griglia widget**
   - mostra la griglia 12-slot (4×3) del tablet;
   - trascina i widget per assegnarli agli slot;
   - sceglie la dimensione del widget (1×1, 2×1, 1×2, 2×2);
   - aggiunge o rimuove widget dalla griglia;
   - il telefono invia la disposizione al backend via `PUT /griglia`;
   - il backend la salva e la serve al tablet via WebSocket, senza riavvio.

5. **Orologio Home**
   - dimensione: 64–176 dp, cursore;
   - peso font: 200, 300, 400, selettore;
   - colore: testo primario, secondario, o colore personalizzato (entro saturazione ≤ 25 %);
   - allineamento: centro, sinistra;
   - anno: on/off;
   - il telefono invia le impostazioni al backend, che le serve al tablet.

6. **Impostazioni**
   - coordinate del meteo (con \"usa la mia posizione\" facoltativo) e nome del luogo;
   - IP del bridge Hue con pulsante \"trova bridge\": prova gli indirizzi della lista ARP su `/description.xml` e mostra i candidati;
   - IP e username del bridge Hue, id del gruppo, nomi delle tre luci;
   - indirizzo e token del backend;
   - pulsante \"verifica\": chiama `GET /stato` e mostra cosa ha risposto.

Non può fare: aggiornare i programmi, spegnere la VM, vedere lo schermo del tablet in streaming.

## Come trova il backend

Passi in ordine, 2 secondi ciascuno:

1. **Ultimo indirizzo noto.** L'app salva IP e token dell'ultimo collegamento e chiama `GET /salute`.
2. **mDNS.** Cerca `_lumenos._tcp` in `.local` (pacchetto `nsd` o `multicast_dns`). Trova `lumenos.local`.

La rete domestica del tablet è `CrystalNet`, sottorete `192.168.99.0/24`: la scansione ARP è veloce, ha meno di 254 indirizzi. La mappa della rete, con gli indirizzi occupati e liberi, è in `PIATTAFORMA.md`.

3. **Tabella ARP.** Legge gli indirizzi noti della sottorete e chiama `GET /salute`, 8 alla volta.
4. **Campo manuale.** \"Indirizzo del backend\", per esempio `192.168.99.150`, più pulsante \"Connetti\".

Quando lo trova, salva IP e data. La scoperta si rifà solo quando la connessione cade.

## Primo collegamento

Al primo avvio il backend accetta un'associazione per 10 minuti. L'app:

1. chiama `POST /associa` senza token;
2. riceve il token una volta sola e lo salva nel keystore Android;
3. genera un **codice QR** con `{\"url\":\"http://192.168.99.150:8080\",\"token\":\"...\"}` da mostrare al tablet;
4. mostra \"Schermo collegato\" quando il tablet compare in `GET /dispositivi`.

Se il QR non è possibile, il telefono mostra gli stessi due valori in chiaro, da copiare a mano.

## Se il backend è spento

L'app non deve sembrare rotta.

- Riga di stato in alto: **"Backend non raggiungibile"**, pallino grigio.
- Gli ultimi dati ricevuti restano visibili, in grigio, con \"Ultimo contatto: 22:41\".
- I comandi sono disattivati al 40 % e, se toccati, dicono solo \"Backend offline\".
- Pulsante **"Riprova"** e pulsante **"Cambia indirizzo"**.
- Se non c'è nessun contatto precedente: schermata di benvenuto con \"Collega il telefono alla stessa rete Wi-Fi del mini PC\" e il campo indirizzo.

Messaggi concreti, mai \"qualcosa è andato storto\":\n\n| Situazione | Testo |\n| --- | --- |\n| Nessuna risposta | \"Il backend non risponde. Controlla che la VM sia accesa e sulla stessa rete.\" |\n| Risponde un altro dispositivo | \"Su questo indirizzo risponde un altro dispositivo.\" |\n| Token rifiutato | \"Chiave non valida. Cancella `/srv/lumenos/config/segreto.txt` nella VM e riavvia il servizio.\" |\n| Backend ok, bridge no | \"Il backend risponde, ma il bridge Hue no. Controlla l'IP del bridge.\" |\n| Chiave Hue errata | \"Chiave Hue non valida. Premi il tasto del bridge e riprova.\" |\n| Sfondo troppo grande | \"Immagine/video troppo grande. Massimo 8 MB.\" |\n| Sfondo inviato | \"Sfondo aggiornato sullo schermo.\" |

## Struttura dell'app

Quattro schede in basso: **Stato**, **Luci**, **Aspetto**, **Griglia**. Una sola riga di stato in alto. Nessun login.

- tema scuro, stessi colori neutri e stessi raggi di `DESIGN.md`;
- aree di tocco 48 invece di 88: qui il dito è più piccolo;
- l'app funziona anche senza il backend: si possono leggere e modificare le impostazioni salvate, che si inviano alla prima connessione.

### Scheda Griglia

Mostra la griglia 12-slot del tablet, con i widget assegnati. Ogni widget ha un'icona e un nome. L'utente può:
- trascinare un widget in uno slot;
- cambiarne la dimensione (1×1, 2×1, 1×2, 2×2);
- rimuovere un widget dallo slot;
- aggiungere widget vuoti per riordinare.

Il telefono invia la configurazione al backend con `PUT /griglia`. Il backend la salva e la serve al tablet.

### Scheda Aspetto

Mostra:
- sfondo attuale (anteprima sfocata);
- pulsante \"Cambia sfondo\": apre la galleria, sceglie foto/video/sequenza;
- luminosità: cursore 10–100 %;
- attenuazione: cursore 30–600 s;
- riduci movimento: toggle.

Il telefono carica il file scelto con `POST /sfondo` (o `POST /sfondo/sequenza` per sequenza foto). Il backend risponde con la nuova versione. Il tablet riceve la versione via WebSocket e fa cross-fade.

## Confini fra i tre pezzi (telefono)

- Il telefono **non parla mai con il tablet**: tutto passa dal backend.
- Il telefono **non parla mai con Hue**: i comandi delle luci passano dal backend.
- Il telefono **non parla mai con Open-Meteo**: le coordinate e gli aggiornamenti passano dal backend.
- Il telefono **non disegna la grafica del tablet**: ha liste, cursori e griglia di configurazione.
- Il telefono **scrive le impostazioni nel backend**: configurazione, griglia, orologio Home, aspetto.
- Il telefono **legge lo stato dal backend**: ora, meteo, luci, sfondo, griglia.
