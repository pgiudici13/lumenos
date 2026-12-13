## Roadmap LumenOS

### Tappa 1 - Chiusa
- Repository git con primo commit
- Solo documentazione, nessun codice

### Tappa 2 - Prototipo interfaccia tablet con dati finti (CHIUSA)
Rifatta da zero il 12 dicembre, perché la prima versione era uno scheletro: tre schermate con testi sovrapposti, nessuno sfondo, nessun widget, un `setState` a ogni pixel di scorrimento.

- [x] Misure in un unico posto: `lib/tema/misure.dart` (colori, raggi, tipografia, durate, griglia)
- [x] `Tela`: la tela di progetto 1280 × 800 si scala su qualunque schermo, senza cambiare una misura
- [x] `Stato` con dati immutabili e un solo punto di lettura; le schermate non calcolano niente
- [x] Font Inter incluso (pesi 200, 300, 400), cifre tabellari su ora e numeri
- [x] Sfondo: quattro profili (notte, alba, salotto, gradiente), dissolvenza 600 ms, parallasse 0.3 ×
- [x] Home: orologio lock-screen personalizzabile (dimensione, peso, colore, allineamento), data, luogo, meteo nell'angolino
- [x] Griglia widget: 12 slot, widget 1×1 / 2×1 / 1×2 / 2×2, posizioni calcolate dalla griglia
- [x] Widget: orario, meteo, luci, musica, data, temperatura, titolo, vuoto
- [x] Pagina Luci: pannello del gruppo con barra unica e tre righe singole
- [x] Animazioni: pressione 0.96 / 120 ms, cambio stato 200 ms, comparsa a cascata 240 ms, scorrimento 300 ms, sfondo 600 ms, pillola dell'indicatore, riempimento delle barre
- [x] Attenuazione dopo 120 s e primo tocco che non esegue altro (velo, in attesa di `screenBrightness`) — tolta nella tappa 2o
- [x] Scorrimento circolare con `PageController`, parallasse senza `setState` per frame
- [x] Prestazioni: `RepaintBoundary` per pannello e sfondo, solo `opacity` e `transform`, colori con alfa dentro il valore, un'immagine di sfondo per volta
- [x] `flutter analyze` pulito, 3 test di widget verdi (Home, griglia, terza pagina)
- [x] `flutter build apk --release --target-platform android-arm64` (APK 16 MB)
- [x] App installata e avviata sul ASUS P00C: tre pagine, scorrimento circolare, modalità immersiva
- [x] Manifest: filtro HOME, `screenOrientation="landscape"`, `keepScreenOn`, Impeller spento, `minSdk`/`targetSdk` 24
- [x] Pacchetto allineato ai documenti: `com.lumenos.screen`
- [x] Documenti corretti dove le misure non tornavano (slot della griglia, angolino meteo, pagina Luci)

### Tappa 2b - Personalizzazione e gesti (CHIUSA)
- [x] Vetro scuro: gradiente scuro, bordo al 16 %, luce alta e bassa, ombra più profonda
- [x] Caratteri: Inter, Manrope, Sora (200 e 300), scaricati e inclusi nel progetto
- [x] Disposizioni della griglia: Classica, Meteo, Luci, Musica — cambiano senza riavvio
- [x] Tendina dall'alto: centro di controllo con stato di tablet, backend, luci, sfondo, interfaccia e comandi rapidi
- [x] Tendina dal basso: impostazioni con carattere, disposizione, sfondo, peso e posizione dell'orologio, dimensione, movimento
- [x] Tocco su un widget: si apre quasi a schermo intero, con la X in alto a sinistra; si chiude anche trascinando in basso
- [x] Scorrimento delle pagine **in loop**, nei due sensi (100 000 pagine virtuali, si parte nel mezzo)
- [x] 7 test di widget verdi: Home, griglia, loop, centro di controllo, impostazioni, widget aperto, pagina Luci
- [x] APK installato sul tablet: tendine, widget aperto, cambio carattere e cambio disposizione provati a mano

Da fare quando il backend esiste (tappa del collegamento, non ancora aperta):

- [ ] Leggere lo stato dal WebSocket invece che da `dati_finti.dart`
- [ ] Scaricare i frame dello sfondo dal backend, con `ETag` e versione
- [ ] Scrivere la luminosità della finestra con `screenBrightness` e togliere il velo
- [ ] Inviare i comandi delle luci e la posizione della musica
- [ ] Misurare i frame sul tablet (sotto 40 ms) e il tocco (sotto 500 ms)

### Tappa 2c - Liquid Glass e correzioni (CHIUSA)
- [x] Barra nera ai lati: la parallasse dello sfondo usciva dall'immagine; ora è una sinusoide su 24 px, continua anche nel giro, con 38 px di margine per lato
- [x] Meteo della Home spostato in basso a destra e senza pannello di vetro
- [x] Vetro rifatto sulla guida `docs/LIQUID-GLASS.md`: tinta traslucida, iridescenza ciano/viola/rosa sotto il 20 %, riflesso speculare, bordo chiaro in alto, frangia fredda/calda (aberrazione cromatica)
- [x] Raggi ridotti al modulo di base 12 (chip 12, riquadri 16, pannelli 20, pannelli grandi 24)
- [x] Comparsa a molla: 480 ms, 16 px dal basso, cascata da 100 ms; pillole spente col solo contorno di 1,5 px
- [x] Veli e attenuazione da nero pieno a `#080B10`

### Tappa 2d - Home personale e widget che si adattano (CHIUSA)
- [x] Lo stato di partenza è **Backend non collegato**: il tablet non dice mai di essere collegato quando il backend non c'è
- [x] Il meteo non lo chiede il tablet: call al backend in futuro, oggi nessuna chiamata e i dati sono dichiarati di prova
- [x] Orologio con tre formati: orizzontale, verticale, analogico (quadrante di vetro con lancette, ridisegnato ogni minuto)
- [x] Orologio con carattere suo, ore 24 o 12, peso, posizione, dimensione
- [x] Sfondo personale: tinta (ambra, ciano, viola, verde) con intensità da 0 a 60 %
- [x] Impostazioni divise in due schede: Aspetto e Orologio Home
- [x] Un widget aperto prende la misura del suo contenuto, non tutto lo schermo
- [x] Dettaglio del meteo: scena del tempo con la temperatura sopra, poi percepita, min/max, vento, umidità, pioggia, alba e tramonto
- [x] 10 test di widget verdi (meteo aperto, orologio analogico)
- [x] APK installato: provati sul tablet il quadrante, il dettaglio del meteo e le due schede delle impostazioni

### Tappa 2e - Vetro della nuova guida e tile esatte (CHIUSA)
- [x] Guida del vetro sostituita con `liquid_glass_flutter_home_dashboard.md`; salvata in `docs/LIQUID-GLASS.md`
- [x] Vetro rifatto: tinta scura + velo bianco 10 % → 3 %, riflesso in alto, bordo 1 px con gradiente, ombra ampia e tenue. Via iridescenza e frangia colorata
- [x] Palette della guida: `#080D16`, testo `#F5F7FC` e `#AEB9CA`, accenti ambra, menta, blu, rosso
- [x] Raggi 14 / 20 / 24 / 28: i widget sono più tondi
- [x] Comparsa 240 ms con 12 px, cascata 80 ms, niente molle; pressione 0.98
- [x] Tile esatte: slot alto (632 − 48) / 3 = 194,67, quindi 3 righe che chiudono a 720 senza pixel avanzati
- [x] Disposizioni rifatte senza doppioni: la temperatura sparisce dalla Home griglia, perché era il meteo due volte sulla stessa pagina
- [x] Pagina Luci ricostruita sulle stesse tile: gruppo 4 × 2, poi tre tile per le luci e una per il bridge
- [x] Scheda del widget aperto sempre un numero intero di tile (meteo 3 × 3, luci 3 × 2, gli altri 2 × 2)
- [x] 10 test verdi; APK installato e guardato: griglia, pagina Luci, dettaglio del meteo

### Tappa 2f - Griglia modificabile e vetro premium (CHIUSA)
- [x] Pressione lunga su un punto vuoto: modifica della griglia con trascinamento, cambio misura (1×1, 2×1, 2×2, 1×2) e pillola "Fine"
- [x] Pressione lunga sulla Home: apre le impostazioni sulla scheda Orologio Home
- [x] Barra nera in fondo allo schermo: era dentro `notte.jpg`; ritagliata e riportata a 1280 × 800. I quattro bordi ora hanno la stessa luminosità
- [x] Via la striscia bianca in alto ai pannelli; al suo posto `BackdropFilter` con sigma 18 dentro `Vetro`
- [x] Impostazioni → Aspetto → **Vetro**: Pieno (sigma 18) o Leggero (sigma 0), la via d'uscita se il tablet fatica
- [x] Luci raggruppate: la tile mostra solo il gruppo e i tre pallini del colore; le tre luci separate, con la scelta del colore, si aprono toccando il widget
- [x] Niente stati falsi: bridge "Scollegato", comandi spenti, "Simula" accende anche il bridge
- [x] 11 test verdi, APK installato: griglia, modifica, dettaglio luci, centro di controllo

### Tappa 2g - Impostazioni come pagina, Home sistemabile, vetro fermo (CHIUSA)
- [x] Scorrimento verso l'alto: le impostazioni sono **una pagina intera** (X in alto a sinistra, quattro sezioni: Aspetto, Orologio, Home, Sistema), non più una tendina dal basso
- [x] Lo scorrimento verso l'alto è spento con una pagina in modifica o con un widget aperto
- [x] Home: un tocco su un punto vuoto apre la modifica del blocco orologio; trascini per spostarlo, tiri l'angolo per ingrandirlo (60–200 %), "Centro" e "Fine"
- [x] Luogo: **Pavia** (era Milano)
- [x] Vetro: sfocatura **solo da fermo**, spenta con un velo traslucido mentre lo schermo si muove
- [x] Centro di controllo rifatto: ora grande, stato, tre blocchi (backend, luci, comandi) in cascata
- [x] Orologio: cinque formati, otto caratteri (tre nuovi arrivati dai font aperti di Google più due variabili), cinque colori; il quadrante analogico è di sole linee, senza vetro
- [x] 12 test verdi, APK installato: Home e modifica, pagina impostazioni, centro di controllo, formato analogico

### Tappa 2h - Schermata di blocco, scambio widget, centro di controllo (CHIUSA)
- [x] La pressione lunga sulla Home **non apre più le impostazioni**: apre la schermata di blocco, con suggerimento, "Orologio", "Centro" e "Fine"
- [x] Tocco sull'orologio in schermata di blocco: **tendina dell'orologio** sovrapposta (980 × 604) con formato, carattere, dimensione, peso, ore, colore, allineamento. Sotto resta la Home, nessuna pagina di impostazioni. Il pannello prende i tocchi anche negli spazi vuoti
- [x] Griglia in modifica: trascinare un widget sopra un altro li **scambia di posto**; se non c'è spazio per tutti torna dov'era in 220 ms. Durante il trascinamento si ridisegna solo il pannello in mano. Il trascinamento non si ferma più a metà: l'albero dei widget non cambia quando il dito afferra un pannello (`ValueListenableBuilder` sempre presente, così il `GestureDetector` non viene ricostruito)
- [x] Widget aperti: ogni widget ha la sua veste da aperto (orario, data, musica, temperatura, titolo), non è più il pannello della griglia ingrandito
- [x] Sfocatura: sigma da 18 a **12** (8 sui controlli piccoli), così il vetro è più fluido
- [x] Centro di controllo rifatto: cursori verticali di **luminosità** (velo scuro sullo schermo) e **volume**, cinque comandi tondi, blocco Sistema. **Niente luci**: quelle hanno la loro pagina
- [x] 16 test verdi (quattro nuovi: pressione lunga senza impostazioni, tendina dell'orologio, regola dello scambio, trascinamento vero sulla griglia), APK installato e provato sul tablet: schermata di blocco, tendina dell'orologio, scambio LumenOS/Data, widget Orario aperto, centro di controllo con i due cursori

### Tappa 2i - Ritocchi e preparazione al collegamento (CHIUSA)
- [x] Il backend si chiama **backend** anche a schermo: niente più "cervello" nel codice, nei testi e nei documenti (`backendRaggiungibile`, "Backend collegato", "Backend non raggiungibile")
- [x] Selettore dei caratteri: ogni pillola mostra il nome **nel proprio carattere**, a 24, anche nella tendina dell'orologio
- [x] Pillola **"Ripristina tutto"** in fondo a ogni sezione delle impostazioni: carattere, sfondo, tinta, griglia, orologio, vetro e movimento tornano come all'avvio
- [x] `lib/collegamento/cliente_backend.dart`: `Indirizzi` (192.168.99.150:8080, `/stato`, `/ws`, `/config`, `/luci`, `/meteo`, `/sfondo`) e `ClienteBackend` con `collega`, `stati`, `comando`, `chiudi`. Oggi il client è `ClienteFinto`: nessuna rete, `collega` risponde sempre "no", i comandi finiscono in `coda`. La tappa 3 scrive `ClienteWebSocket` e il resto dell'app non cambia. Il tablet non parla con Hue: manda `PUT /luci` al backend
- [x] Animazioni sistemate: il pannello dell'orologio entra con dissolvenza e scala 0,97 → 1; la barra della schermata di blocco sale di 10 px; un widget lasciato scivola dal dito alla tile in 220 ms invece di saltare indietro; la cascata dei pannelli è 100 ms come da `DESIGN.md`
- [x] 19 test verdi (tre nuovi: caratteri nel loro carattere, ripristino, cliente finto), `flutter analyze` pulito

### Tappa 2l - Fluidità: vetro, pagine, cursori (CHIUSA)
- [x] Sfocatura ridotta a **sigma 6** (3,6 sui controlli piccoli) e sempre spenta in movimento; il velo bianco è composto dentro il gradiente della tinta, un livello in meno per pannello
- [x] `MovimentoSchermo.fermo()` da 90 a 180 ms: il filtro non si accende e spegne fra due gesti vicini
- [x] Centro di controllo **senza sfocatura** (`senzaSfocatura`), tinta quasi opaca più densa: resta leggibile e non costa filtro
- [x] Sfondo: scena, velo e tinta dentro un `RepaintBoundary` sotto le trasformazioni di parallasse
- [x] Cursori: riempimento locale a ogni frame (`ValueNotifier` + `RepaintBoundary` della barra), percentuale in casella fissa, valore allo stato solo al rilascio; velo della luminosità a passi del 5 %
- [x] Misure sul tablet (`dumpsys SurfaceFlinger --latency`, 5 swipe per giro): scorrimento da 33,1 % a 8,2 % di frame sopra 20 ms (media 18,2 ms). Trascinamento del blocco della Home: 0 % sopra 20 ms, mediana 16,7 ms
- [x] Cursori del centro di controllo: mediana 33,4 ms (30 fps); il riempimento segue il dito, il tetto è il ridisegno dello schermo intero del pannello, non il codice dell'app
- [x] 19 test verdi, `flutter analyze` pulito, APK 16,8 MB installato e guardato: Home, blocco, tendina dell'orologio, griglia, centro di controllo, impostazioni

### Tappa 2m - Tendina delle app, scheda che si estende, luci insieme (CHIUSA)
- [x] Lo scorrimento verso l'alto apre la **tendina delle app**, non più le impostazioni: quattro tile (Meteo, Luci, Orologio, Impostazioni), sotto la cartella **Altre app** con le pillole di Android (Impostazioni, Wi-Fi, Schermo, Info tablet). Il canale `com.lumenos.screen/sistema` in `MainActivity.kt` lancia gli intenti: nessuna libreria in più. Fuori da Android le pillole non fanno niente
- [x] Versione a schermo: **alpha 0.6** in un solo posto (`lib/versione.dart`), nella tendina delle app e nella sezione Sistema
- [x] Il widget aperto **parte dalla sua tile** e si estende fino alla misura piena (240 ms), invece di comparire al centro con una scala
- [x] Scena del meteo rifatta: solo cielo a gradiente, un bagliore tenue del colore della condizione e il velo per il testo. Via sole, nuvole a pallini, gocce, fiocchi e fulmine
- [x] Luci: la pagina comanda **tutte e tre insieme**; le singole stanno in un sotto-menu "Ogni luce" con luminosità e colore per lampada. Tile "Colore di tutte" e tile del bridge
- [x] 21 test verdi (tre nuovi: la tendina delle app con la versione, il sotto-menu delle luci, la scheda che parte dalla tile), `flutter analyze` pulito, APK installato e guardato: tendina, dettaglio del meteo, pagina Luci, sotto-menu, scheda Orario

### Tappa 2n - Vetro fermo, niente simulazioni, sezione Sfondo (CHIUSA)
- [x] La scheda di un widget (e il dettaglio delle luci dentro) si sfoca **solo nella posizione finale**: durante l'apertura è traslucida, il filtro entra 260 ms dopo la fine dell'animazione (`Misure.pausaVetro`) e si spegne subito se la scheda si richiude
- [x] Via il pulsante **Simula**: niente stati finti nel centro di controllo e nella pagina Sistema. Il backend si collega da solo (`Stato.collega`); senza backend lo schermo lo dice
- [x] Via la riga "Dati di prova" dalle impostazioni
- [x] Impostazioni: nuova sezione **Sfondo** con profilo, riga "Ora", riquadro **"La tua immagine"** (dal telefono, con il collegamento: non ancora attivo), tinta e intensità. Aspetto resta con carattere, disposizione, vetro e movimento
- [x] 24 test verdi (tre nuovi: sfocatura solo a scheda ferma, Simula sparito, sezione Sfondo), `flutter analyze` pulito, APK installato e guardato

### Tappa 2o - Sempre acceso (CHIUSA)
- [x] Via l'**attenuazione**: niente più velo nero dopo 120 s, niente timer, niente campo `attenuaDopo`. Lo schermo resta alla luminosità scelta finché non la cambi
- [x] Un test aspetta 130 s e controlla che il primo tocco apra subito un widget
- [x] La luminosità **automatica** dal sensore di luce è stata provata e poi tolta: cambiare lo schermo da sola era un casino
- [x] Documenti allineati: `DESIGN.md`, `STRUTTURA.md`, `FUNZIONI.md`, `PIATTAFORMA.md`, `VISIONE.md`, `APP_TELEFONO.md`

### Tappa 2p - Le scelte restano dopo un aggiornamento (CHIUSA)
- [x] Configurazione personale in `files/config_locale.json`, nella memoria privata dell'app: carattere, sfondo, tinta e intensità, vetro, movimento, luminosità, orologio, griglia dei widget, volume
- [x] Canale `com.lumenos.screen/dati` in `MainActivity.kt` (`leggi`, `scrivi`): nessuna libreria in più. Scrittura atomica su file temporaneo
- [x] `Stato.caricaConfigurazione()` prima di `runApp`; salvataggio una volta sola dopo 400 ms da ogni cambio, e solo se il testo è diverso dall'ultimo scritto
- [x] Importazione campo per campo: un valore rovinato usa quello iniziale, il resto resta. Una griglia con slot sovrapposti o fuori misura si scarta
- [x] 28 test verdi (due nuovi: giro completo esporta e importa, copia rovinata), `flutter analyze` pulito
- [x] Provato sul tablet: carattere Manrope e sfondo "Alba" scelti, poi APK reinstallato con `adb install -r`: sono rimasti

### Tappa 3 - Backend (APERTA, piano pronto)
- [x] Specifiche scritte in `docs/BACKEND.md` e `docs/FUNZIONI.md`
- [x] Misure della VM e della rete in `docs/PIATTAFORMA.md`
- [x] Piano in dodici passi in `docs/PIANO-BACKEND.md`
- [x] Nuovo vincolo: il backend gira in un **container da 512 MB**, non in una VM da 2 GB; il processo sta sotto 150 MB
- [x] Passo 0: SDK Dart (`/tmp/flutter-sdk/flutter/bin/dart`, 3.14.3), `pubspec.yaml`, `bin/lumenos.dart`, `GET /salute`
- [x] Passo 1: stato immutabile, `seq`, fotografia in `cache/stato.json` (dopo un riavvio lo stato e `seq` restano)
- [x] Passo 2: WebSocket (`/ws` e `/stream`), lettura `/stato`, `/stato/aspetto`, `/stato/griglia`, `/stato/orologio_home`
- [x] Misure: `dart analyze` pulito, 9 test verdi, binario AOT a **12,6 MB di RAM**, due stati ricevuti sul WebSocket
- [ ] Passo 3: orologio `Europe/Rome` allo scatto del minuto
- [x] Passo 4: `GET`/`PUT /config` con validazione, scrittura atomica e stato riallineato
- [x] Passo 5: meteo Open-Meteo, cache su disco e nuovi tentativi (misurato: Pavia 4,8 °C, sereno, alba 07:52)
- [x] Passo 6: luci Hue v1 (`GET /lights`, comandi gruppo e singole, `PUT /luci` del tablet, `POST /prova`), provate con un finto bridge: 55 % → `bri 140`
- [x] Passo 7: sfondo statico ritagliato 16:10, 1280 × 800, sfocato e scurito una volta sola, cache per impronta, `ETag` e `304` (niente video, niente sequenza)
- [x] Passo 8: griglia validata (12 slot, misure, sovrapposizioni, doppioni) con `PUT /griglia`, versione che cresce, stato aggiornato
- [ ] Passo 8: griglia 12 slot e orologio Home
- [x] Passo 9: musica (elenco dalla cartella, `Range` 206, comandi inoltrati al tablet, posizione). Titolo e artista dal nome del file: i tag non si leggono, la durata è 0
- [x] Passo 10: token in `config/segreto.txt` (permessi 600, confronto a tempo costante), `401` senza token, `POST /associa` nei primi 10 minuti, `--senza-token` solo per le prove
- [x] Passo 11: container Docker da 512 MB costruito (`Dockerfile`, `compose.yaml`, `image: lumenos:latest`), `health: healthy`, dati che restano dopo `down` e `up`
- [x] Passo 12: `dart analyze` pulito, 49 test verdi, `/stato` in **1,5 ms**, **4,4 MB** di RAM nel container (tetto 150 MB), avvio sotto un secondo
- [x] `ClienteWebSocket` nel tablet: stato dal WebSocket, comandi via HTTP, riconnessione 5 s poi 30 s, lettura del JSON in `lib/collegamento/lettura_stato.dart`
- [x] Permesso `INTERNET` nel manifest di release (prima mancava: l'APK di release non si collegava)
- [x] APK installato sul tablet: WebSocket collegato al backend del Mac, meteo vero (4°, sereno), ora e data dal backend
- [x] Permesso della memoria e lettura di `/sdcard/lumenos.json` dal canale Android: il file viene letto e cancellato, il tablet si collega con il token del file
- [x] Schermata di blocco: `FLAG_SHOW_WHEN_LOCKED` e `FLAG_DISMISS_KEYGUARD` nella `MainActivity`; dopo lo spegnimento dello schermo la Home è subito visibile (`mShowingLockscreen=false`)
- [x] Pacchetto per il mini PC (`backend/crea_pacchetto.sh`): due binari Linux, Dockerfile, compose, `installa.sh`, `INSTALLA.md`; provato in locale sulla porta 8099
- [x] App del tablet a tutto schermo (Meteo, Bridge Hue) invece che come schede delle misure di un widget; trascinamento verso il basso chiude la pagina e poi la tendina
- [x] Bridge Hue configurato dal tablet: nuova rotta `PUT /luci/bridge`, pagina con indirizzo, porta, nome utente e gruppo
- [ ] Prova in rete vera, dal mini PC: oggi il tablet passa da `adb reverse` perché il Mac non accetta connessioni in entrata sulla 8080

### Tappa 4 - Telefono (NON fatta)
- [ ] App Flutter Android: Samsung Galaxy S26, Android 16
- [ ] Scoperta del backend nella rete `192.168.99.0/24`
- [ ] Comandi e impostazioni: aspetto, sfondo, griglia, orologio
- [ ] `flutter analyze` pulito, APK, `GET /stato`

### Tappa 5 - Test generale (PENDING)
- [ ] Verifica integrazione completa: backend + tablet + telefono
- [ ] Test end-to-end: modifiche dal telefono arrivano sul tablet
- [ ] Test rete: `curl http://localhost:8080/salute` dalla macchina host
- [ ] Verifica performance: frame < 40 ms sul tablet, reattività sul telefono
- [ ] Documentazione finale aggiornata
