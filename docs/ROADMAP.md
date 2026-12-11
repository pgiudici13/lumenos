# Roadmap

Otto tappe, in ordine. Ogni tappa finisce con una verifica misurabile. Non si passa alla tappa dopo se la verifica non passa.

## 1. Documentazione

Questi otto file (`VISIONE`, `DESIGN`, `STRUTTURA`, `FUNZIONI`, `BACKEND`, `PIATTAFORMA`, `APP_TELEFONO`, `ROADMAP`), riletti e corretti prima di scrivere codice, più il README di ogni cartella e `AGENTS.md` nella radice.

**Fatto quando:** i documenti non si contraddicono; ogni misura di `DESIGN.md` è realizzabile; la configurazione copre ogni valore che cambia; i tre programmi hanno confini chiari; `AGENTS.md` contiene i comandi veri e i fatti misurati.

## 2. Prototipo dell'interfaccia con dati finti

Solo il programma `tablet/`: tre schermate su tela 1280 × 800, scorrimento, vetro, sfondo sfocato preso da un file. Dati inventati in un file locale. Nessuna rete. Si prova su desktop Flutter, poi subito sul tablet con `adb install`.

**Fatto quando:** gira senza errori; lo scorrimento è fluido sul tablet vero; la sfocatura non viene calcolata nell'app; le misure si leggono a un braccio.

## 3. Backend nella VM con dati finti

`backend/` compilato e avviato nella VM: server HTTP e WebSocket, orologio vero, stato finto per meteo e luci, configurazione letta da file, token di associazione.

Prima la VM va creata sul mini PC (Incus, Debian 13, passi in `PIATTAFORMA.md` 1.1) e si legge `uname -m` per sapere se compilare per `arm64` o per `x64`. Poi l'eseguibile, systemd, indirizzo `.150` prenotato nel router, mDNS `lumenos.local` attivo.

**Fatto quando:** il primo `curl http://192.168.99.150:8080/salute` risponde; un client generico riceve lo stato a ogni cambio, e l'orologio allo scatto del minuto; il file di configurazione mancante non fa cadere il servizio; avvio sotto 1 secondo; RAM sotto 200 MB; il backend risponde a `lumenos.local` dopo un riavvio del router.

## 4. Meteo

Open-Meteo collegato davvero, coordinate da configurazione, cache su disco, gestione errori.

**Fatto quando:** con la rete staccata lo stato mostra gli ultimi dati con l'ora; con la rete attiva si aggiorna entro 12 minuti; la richiesta dal tablet forza l'aggiornamento.

## 5. Luci

Hue via bridge locale: gruppo più tre luci, stato ogni 10 secondi, coda dei comandi, conversione percentuale → `bri`.

**Fatto quando:** accendere reagisce sotto 1 secondo dal tablet; la luminosità del gruppo arriva uguale alle tre; staccando il bridge lo stato dice "Bridge non raggiungibile" e il servizio non si blocca.

## 6. Tablet sul muro

Il tablet ASUS P00C, in kiosk: APK `android-arm64` con Impeller spento, avvio da ADB, filtro HOME più ricevitore `BOOT_COMPLETED`, schermo sempre acceso, modalità immersiva, QR di collegamento, stato offline, Home con orologio lock-screen al centro e meteo nell'angolino fisso, griglia widget 12-slot ricevuta dal backend.

**Fatto quando:** dopo 10 riavvii il tablet torna da solo sulla Home; le quattro impostazioni di sistema (`screen_off_timeout`, `policy_control`, `stay_on_while_plugged_in`, `keepScreenOn`) sono attive; con il backend spento mostra gli ultimi dati con la riga di stato "Cervello non raggiungibile"; la luminosità cala e risale senza permessi di sistema; la Home mostra l'orologio al centro e il meteo nell'angolino; la griglia widget riceve la disposizione dal backend e la disegna; nessun frame oltre 40 ms; batteria stabile con l'alimentatore.

## 7. App del telefono

Stato live, luci, aspetto, griglia widget, orologio Home, impostazioni, associazione, QR per il tablet, schermata "Backend non raggiungibile".

**Fatto quando:** il telefono trova il backend dopo un riavvio del router; cambiare sfondo (foto statica o animato) aggiorna il tablet senza riavvio in meno di 5 secondi; la griglia widget composta sul telefono appare sul tablet senza riavvio; le impostazioni dell'orologio Home (dimensione, peso, colore, allineamento) cambiano sul tablet; con il backend spento i testi sono quelli previsti ("Backend non raggiungibile").

## 8. Musica

Libreria locale nella VM (`/srv/lumenos/musica/`), file serviti via HTTP, **riproduzione sul tablet** con `just_audio`, comandi dal telefono, posizione riportata dal tablet con `POST /musica/posizione`. Il backend non decodifica audio.

**Fatto quando:** il telefono avvia e mette in pausa un brano; il tablet mostra brano, artista e posizione senza perdere fluidità.

## Dopo

Raccolte ma non pianificate: sensore di luce per la luminosità automatica, sveglia, scorciatoie del telefono, aggiornamento dei programmi dal backend. Non si iniziano finché le otto tappe non sono chiuse.
