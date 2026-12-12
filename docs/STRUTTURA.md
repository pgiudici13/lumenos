# Struttura

Il tablet mostra due tipi di pagina: **Home** e **griglia widget**. Lo scorrimento è orizzontale, con il dito, e **in loop**: dopo l'ultima pagina si torna alla prima, nei due sensi.

Misure su tela **1280 × 800**, in dp. Il tablet riceve stato, griglia e sfondo dal backend; in più tiene una **personalizzazione locale** (carattere, disposizione, sfondo, orologio, movimento) che si cambia dal tablet stesso. Quando il backend c'è, gli stessi valori si salvano in `config.json` e arrivano dal telefono.

## Struttura comune

| Zona | Posizione | Contenuto |
| --- | --- | --- |
| Sfondo | tutto lo schermo, strato 0 | frame sfocato dal backend (PNG o sequenza), parallasse 0.3× durante lo scorrimento |
| Intestazione | x 64, y 40 | nome schermata a 28, 40 %, tranne in Home dove è assente (home non ha titolo, vale solo l'orologio) |
| Corpo | fra 88 e 720 | contenuto sulla griglia |
| Indicatore | centro in basso, y 728 | tre puntini: attivo = pillola 32 × 8, inattivo = cerchio 8, distanza 16. y 728 garantisce marginine 64 dal basso (800 − 64 − 8 = 728) |
| Riga di stato | a destra, x 1000–1216, y 40 | solo se il backend non risponde: pallino + "Backend non raggiungibile", 22 |

Regole comuni:
- ogni pagina occupa tutto lo schermo, senza margini fra le pagine;
- lo scorrimento parte dopo **24 px** orizzontali o **300 px/s**;
- un trascinamento verticale non cambia pagina;
- le barre di luminosità **non** si trascinano in orizzontale: si tocca il punto scelto;
- nessun pulsante "indietro": si torna alla Home scorrendo;
- lo schermo **non si abbassa da solo**: resta alla luminosità scelta finché non la cambi dal cursore;
- se il backend non manda dati, restano gli ultimi ricevuti al 40 % con l'ora del ricevimento.

## 1. Home (pagina separata)

La Home non fa parte della griglia. È una pagina a sé stante, dedicata all'orologio lock-screen.

| Elemento | Posizione | Cosa fa al tocco |
| --- | --- | --- |
| Blocco (ora, data, luogo) | centro a **640, 300** di serie; si sposta trascinandolo in modifica | niente (il tocco su un punto vuoto apre la modifica) |
| Ora `HH:mm` | dentro il blocco, corpo personalizzabile (default 176) | niente |
| Data ("venerdì 11 dicembre") | sotto l'ora | niente |
| Luogo ("Pavia") | sotto la data | niente |
| Meteo (basso a destra, senza pannello) | bordo destro 64, bordo basso 96, largo al massimo 380 | chiede al backend un aggiornamento immediato |

**Un tocco o una pressione lunga su un punto vuoto della Home** apre la **schermata di blocco**: non è la pagina delle impostazioni, è la Home ferma con il blocco pronto da sistemare, come la schermata di blocco di un telefono. Lì si trascina il blocco per spostarlo, si tira l'angolo in basso a destra per ingrandirlo (da 0,6 a 2 volte, lo "stretch" di iOS), "Centro" lo rimette al suo posto e "Fine" esce.

In basso ci sono il suggerimento e tre pillole: **Orologio**, **Centro**, **Fine**.

**Toccando l'orologio** (o la pillola "Orologio") si apre la **tendina dell'orologio**: un pannello sovrapposto di 980 × 604, con il velo nero al 55 % dietro, che sta sopra la Home. Dentro ci sono formato, carattere, dimensione, peso, ore, colore e allineamento, su righe da 170 di etichetta e pillole in `Wrap`. Si chiude con la X, con "Fatto" o con un tocco sul velo, e si torna alla Home in modifica: **sotto non c'è nessuna pagina di impostazioni**. Il pannello prende i tocchi anche negli spazi vuoti, così un tocco sul bordo non lo chiude per sbaglio.

Mentre la Home è in modifica o la tendina è aperta lo scorrimento verticale è spento: il dito serve al blocco, non a cambiare schermata.

L'orologio è personalizzabile dal tablet (e in futuro dal telefono):
- **Formato**: orizzontale ("13:47" su una riga), verticale (ore sopra i minuti, corpo 0,78 × dimensione), in linea (ore grandi e minuti più piccoli di fianco), esteso (ora grande più data e luogo sotto, come una schermata di blocco), analogico (quadrante di sole linee, senza vetro)
- **Dimensione**: da 64 a 176 dp (default 176). Nell'analogico è il diametro diviso due: 176 → quadrante da 352
- **Peso**: 200, 300, 400 (default 200)
- **Carattere**: quello dello schermo, oppure uno suo fra otto: Inter, Manrope, Sora, Space Grotesk, DM Sans, Bebas Neue, Playfair, JetBrains Mono. I quattro variabili prendono il peso dalle `FontVariation`
- **Ore**: 24 (default) o 12 con AM/PM
- **Colore**: bianco (default), ambra, blu, menta, rosa
- **Allineamento**: centro o sinistra

Il quadrante analogico è vuoto: contorno di 1 px, 60 tacche e due lancette, nessun pannello, nessuna ombra, nessuna sfocatura. Le lancette si muovono allo scatto del minuto con un'animazione di 600 ms verso la posizione nuova: nessun movimento in loop.

Il meteo sta in basso a destra, **senza pannello di vetro**: solo testo sullo sfondo, allineato a destra.
- Icona meteo: 36 × 36, a sinistra della temperatura
- Temperatura: corpo 72, sulla stessa riga dell'icona
- Condizione: corpo 28, 64 %
- Min / max e vento sulla stessa riga: corpo 22, 40 %
- Bordo destro a 64, bordo basso a 96: resta sopra l'indicatore delle pagine (y 728)

Il meteo era in alto a destra dentro un pannello di 216 × 236 con l'icona sopra il numero: ora il numero si legge da lontano e il pannello non copre più lo sfondo in alto.

Meteo vecchio: dati al 40 % e ora dell'ultimo aggiornamento al posto di min/max. Nessun dato: "—" e "Meteo non disponibile".

La Home NON ha slot: è solo orologio + meteo in basso a destra. Le pagine con griglia sono le pagine widget.

## 2. Griglia widget (12 slot)

Griglia 4 colonne × 3 righe. Ogni tile è **270 × 194,67 dp**, con un canalino di 24: 4 × 270 + 3 × 24 = 1152, 3 × 194,67 + 2 × 24 = 632. Un widget occupa **1, 2 o 4 tile intere** (1×1, 2×1, 1×2, 2×2): non esistono mezze tile, e le quattro disposizioni riempiono sempre tutti e 12 gli slot senza sovrapposizioni. Un widget può occupare 1, 2×1, 1×2 o 2×2 slot, come configurato dal telefono.

| Dimensione widget | Slot | Dimensione |
| --- | --- | --- |
| 1 slot (1×1) | 1 | 296 × 224 |
| 2×1 (orizzontale doppio) | 2 | 668 × 224 |
| 1×2 (verticale doppio) | 2 | 296 × 472 |
| 2×2 (quadro) | 4 | 668 × 472 |

I widget disponibili (predefiniti):
- orario (con data e luogo)
- meteo (icona, temperatura, condizione, min/max, vento)
- luci (interruttore gruppo + barra + tre pallini del colore; le tre luci separate si aprono toccando il widget)
- musica (icona, stato, avanti/pausa/indietro)
- data (giorno mese anno)
- temperatura (solo valore grande)
- titolo (testo libero)
- vuoto (spazio, per layout)

Il telefono compone la griglia: quali widget, in quale slot, di quale dimensione. La disposizione viene salvata nel backend e servita al tablet via WebSocket. Il tablet si Limità a disegnare.

**Posizionamento slot**: il primo slot della prima riga inizia a x = 64, y = 88. Ogni slot è largo 270 (3 colonne di griglia) e alto 194, il passo è 294 in orizzontale e 218 in verticale: il canalino di 24 sta fra uno slot e il successivo.

Esempio: slot 5 (seconda riga, prima colonna) = x 64, y 88 + 218 = 306.

Lo scorrimento è orizzontale per riga: scorrendo a destra si va alla riga seguente se si arriva alla fine. Un widget 2×2 occupa 4 slot e viene visualizzato come blocco unico.

## 3. Luci (pagina widget)

Le tre lampade si comandano **insieme**: un comando solo le accende, le spegne e dà a tutte la stessa luminosità. Le singole luci stanno in un **sotto-menu** ("Ogni luce"), che si apre sopra la pagina e si chiude con la X.

| Elemento | Posizione | Cosa fa al tocco |
| --- | --- | --- |
| Pannello gruppo | x 64–1216, y 88–501 (1152 × 413), padding 32 | — |
| Interruttore gruppo | cerchio 140, primo elemento a sinistra | accende o spegne tutte e tre |
| Stato gruppo | accanto al pulsante, corpo 40 ("Accese"/"Spente") | — |
| Nota del gruppo | "Tutte insieme · 2 di 3 · 40 %", oppure "Diverse fra loro · 2 di 3" | — |
| Barra luminosità di tutte | larga 360, altezza 14 | tocca un punto = stessa luminosità a tutte e tre |
| Percentuale | a destra della barra, larga 110, corpo 72, allineata a destra | — |
| Tile **Ogni luce** | x 64–628, y 545–720 (2 tile) | apre il sotto-menu |
| Tile **Colore di tutte** | x 676–946, y 545–720 | sei pallini: stesso colore alle tre |
| Tile **Bridge** | x 970–1216, y 545–720 | stato del bridge Hue, non un comando |

Il sotto-menu è un pannello di 1010 × 470 al centro: intestazione con X, poi una riga per luce con cerchio dell'interruttore, nome, barra di 260, percentuale e i sei pallini del colore. Tutte le righe hanno la stessa altezza; le barre seguono il dito e il valore passa allo stato a ogni tocco.

Bridge non raggiungibile: pannello al 40 %, "Bridge non raggiungibile" al posto dello stato; i comandi vanno in coda nel backend (un tentativo ogni 5 s, massimo 3); se un comando fallisce la barra torna al valore precedente in 200 ms.

Backend non raggiungibile: comandi disattivati, stato al 40 %, riga di stato in alto a destra.

## 4b. Tendina delle app (cassetto)

Si apre con lo **scorrimento verso l'alto** e prende tutto lo schermo. È la pagina delle app: LumenOS è il launcher del tablet, quindi da qui si aprono anche le schermate di Android.

| Zona | Contenuto |
| --- | --- |
| Intestazione (y 32–96) | "LumenOS" a 52 con la versione accanto ("alpha 0.6", ambra), a destra "Tutte le app, in un posto" e la X tonda da 52 |
| Riga "App di LumenOS" | Quattro tile da 270 × 194, canale 24: Meteo, Luci, Orologio, Impostazioni. Tocco: la prima apre il dettaglio del meteo in una scheda di 858 × 632, la seconda quello delle luci (858 × 412), la terza le impostazioni su Orologio, la quarta le impostazioni su Aspetto |
| Cartella **Altre app** | Pannello di 1152 × 168, con l'icona della cartella e l'etichetta "Cartella · Altre app": quattro pillole per Impostazioni Android, Wi-Fi, Schermo, Info tablet. Ogni pillola lancia un intento di sistema dal canale `com.lumenos.screen/sistema` di `MainActivity.kt`; senza Android la pillola non fa niente e non fa rumore |

La tendina entra dal basso con dissolvenza e 8 % di scorrimento, 320 ms. Le impostazioni di LumenOS non si aprono più con il gesto diretto: dal cassetto, e dal comando "Impostazioni" del centro di controllo.

## Luminosità

Il tablet non cambia la luminosità di sistema: usa un **velo scuro** sopra lo schermo, con il valore 10–100 % (`Aspetto.luminosita`). Nessun permesso speciale.

Lo schermo **resta sempre alla luminosità scelta**: non c'è nessun abbassamento automatico dopo un po' di tempo. Con `keepScreenOn` nel manifest lo schermo non si spegne.

Non c'è la luminosità automatica: una lampada che accende il sensore cambierebbe lo schermo da sola, e il tablet è anche il launcher. Conta solo il cursore.

### Le scelte restano

Le scelte personali (carattere, sfondo, tinta e intensità, vetro, movimento, luminosità, orologio con dimensione colore formato posizione scala, griglia dei widget, volume) stanno in un file JSON nella memoria privata dell'app: `files/config_locale.json`. Android conserva quella memoria quando l'app si aggiorna, quindi `adb install -r` non cancella niente.

- `lib/salvataggio/copia_configurazione.dart` fa la conversione: solo i campi scelti, con un controllo su ognuno, così un file rovinato non butta via il resto.
- `lib/salvataggio/config_locale.dart` parla con Android sul canale `com.lumenos.screen/dati` (`leggi`, `scrivi`): niente librerie in più.
- `Stato.caricaConfigurazione()` si chiama in `main()` prima di `runApp`; dopo ogni cambio si scrive una volta sola, dopo 400 ms.
- Ora, meteo e luci non finiscono nel file: arrivano dal backend a ogni avvio. "Ripristina tutto" riscrive i valori di partenza, file compreso.
- Si perdono le scelte solo disinstallando l'app o cambiando il certificato dell'APK.

## Gesti

| Gesto | Effetto |
| --- | --- |
| Trascinamento orizzontale | cambia pagina, in loop nei due sensi |
| Trascinamento verso il basso | apre il **centro di controllo** dall'alto |
| Trascinamento verso l'alto | apre la **tendina delle app** (cassetto), se non c'è niente aperto e nessuna pagina è in modifica |
| Trascinamento sulla tendina aperta | chiude il centro di controllo (in su) o lo apre (in giù) |
| Tocco sul velo scuro | chiude il centro di controllo |
| Tocco sulla X in alto a destra (cassetto) o in alto a sinistra (impostazioni) | chiude la pagina |
| Tocco su "Ripristina tutto" (in fondo a ogni sezione) | rimette tutto come all'avvio |
| Tocco breve su un widget | apre il widget quasi a schermo intero |
| Tocco sulla X in alto a sinistra | chiude il widget aperto |
| Trascinamento verso il basso con un widget aperto | chiude il widget |
| Tocco breve su un comando | esegue l'azione; il controllo scende a 0.96 per 120 ms. Ha sempre la precedenza sul tocco che apre il widget |
| Pressione lunga su un punto vuoto della griglia | entra in **modifica**: trascina per spostare, il pulsante ⤢ cambia la misura, "Fine" esce |
| Tocco su un punto vuoto della Home | entra in **modifica** del blocco orologio: trascina, angolo per ingrandire, "Fine" esce |
| Pressione lunga su un punto vuoto della Home | apre la **schermata di blocco**: niente impostazioni, solo il blocco da sistemare |
| Tocco sull'orologio in schermata di blocco | apre la **tendina dell'orologio** (920 × 572) sopra la Home |
| Tocco sul velo o su "Fatto" nella tendina dell'orologio | chiude la tendina, la Home resta in modifica |
| Doppio tocco | nessun effetto |

## 4. Centro di controllo (tendina dall'alto)

Pannello a tutta larghezza, margine 24, altezza **452**, raggio 28, vetro scuro quasi opaco, **senza sfocatura**. Dietro, velo nero al 55 %.

| Zona | Contenuto |
| --- | --- |
| Riga del titolo (altezza ~70) | Ora 52 + data e luogo a 28, 64 %, sulla stessa riga di base. A destra la pillola di stato (pallino + "Backend collegato" o "Backend scollegato", menta o rosso) e il pulsante tondo ↑ da 52 |
| Blocco **Schermo e audio** (flex 5) | Due cursori verticali larghi 52 e alti 80–240: **Luminosità** (10–100 %) e **Volume** (0–100 %). Ognuno ha icona, nome e percentuale sopra, barra in mezzo. Barra della luminosità bianca, quella del volume menta. Il cursore segue il dito a ogni frame con un `ValueNotifier` suo, senza ricostruire la tendina; la percentuale sta in una casella di larghezza fissa, così il numero non sposta niente |
| Blocco **Comandi** (flex 4) | Quattro cerchi da 60 con etichetta sotto: Sfondo, Meteo, Movimento, Impostazioni. Acceso = ambra. Lo stato del backend non si simula: lo dice il backend |
| Blocco **Sistema** (flex 4) | Backend, ultimo dato, tablet, bridge Hue, più una riga in fondo che dice se i dati arrivano dal backend |
| Comparsa | I tre blocchi entrano in cascata (100 ms l'uno dall'altro) |

Le **luci non stanno qui**: hanno la loro pagina. La luminosità è un **velo scuro** sopra lo schermo (non la luminosità di sistema di Android): al 100 % non c'è velo, al 10 % copre il 49,5 %. Il velo si aggiorna a passi del 5 % (occupa tutto lo schermo: ridipingerlo a ogni pixel costa un frame), il valore esatto arriva al rilascio del dito. Il volume è un valore dello stato (`Musica.volume`), pronto per `just_audio` alla tappa 8: anche lui è tenuto in un `ValueNotifier` mentre il dito trascina e passa allo stato al rilascio.

All'avvio lo stato è **"Backend non collegato"**: il backend non esiste ancora e il tablet non finge il contrario. Non c'è nessun pulsante di simulazione: quando il backend risponde, lo stato cambia da solo (`Stato.collega`). Senza collegamento il comando Meteo non fa niente.

## 6. Impostazioni (pagina intera)

Non è una tendina: si apre dal cassetto delle app (o dal comando "Impostazioni" del centro di controllo) e prende tutto lo schermo. Con la X in alto a sinistra si chiude.

| Zona | Contenuto |
| --- | --- |
| Intestazione (y 28–76) | X tonda da 48 a sinistra, "Impostazioni" a 48 accanto, "LumenOS · tablet" a 22, 32 % a destra |
| Colonna di sinistra (larga 300) | Cinque pillole: Aspetto, Orologio, Home, Sfondo, Sistema. In basso "Restano sul tablet." |
| Contenuto (a destra, scorrevole) | Righe con etichetta di 220 a sinistra e controlli in `Wrap` a destra; il cambio di sezione entra con dissolvenza e 4 px dal basso (300 ms) |

**Aspetto**: carattere dello schermo (i nomi brevi degli otto caratteri, **ognuno scritto nel suo carattere**, a 24), disposizione, vetro (Pieno / Leggero), movimento (Pieno / Ridotto). Sfondo e tinta hanno la loro sezione.

**Orologio**: formato (cinque), carattere (Schermo più otto caratteri), ore (24 / 12), peso (200 / 300 / 400), colore (bianco, ambra, blu, menta, rosa), dimensione (barra 64–176), allineamento (centro / sinistra).

**Home**: "Sistema la Home" (chiude la pagina e mette la Home in modifica), "Al centro", barra dell'ingrandimento (60–200 %).

**Sfondo**: profilo (quattro pillole: Notte, Alba, Salotto, Gradiente), riga "Ora" con il profilo in uso, riga **"La tua immagine"** (dal telefono, con il collegamento: non è ancora attivo), tinta e intensità della tinta.

**Sistema**: versione ("LumenOS · alpha 0.6"), stato del backend (solo lettura: "Collegato"/"Scollegato", niente interruttori), bridge Hue, dati del tablet. Non ci sono più i "dati di prova": l'app è pronta e aspetta il backend.

In fondo a **ogni** sezione c'è un separatore e la pillola **"Ripristina tutto"**: rimette carattere, sfondo, tinta, griglia, orologio, vetro e movimento come all'avvio, senza chiedere conferma. Sotto, una riga spiega cosa torna indietro.

La tinta si disegna sopra lo sfondo e sotto i pannelli: è il modo di ritagliare lo sfondo sul colore della stanza senza cambiare foto. Senza tinta l'intensità resta 0.

Pillola: altezza 48, raggio **14**, padding orizzontale 16. Accesa: fondo ambra al 14 % e bordo ambra. Spenta: solo contorno bianco di **1 px**, testo al 64 %. Nel selettore dei caratteri il nome è scritto **nel carattere stesso**, a 24, e il pillola cresce se serve.

## 6. Widget aperto

Un tocco su un widget lo apre, ma **non sempre a tutto schermo**: ogni widget ha la misura che serve al suo contenuto e la scheda sta al centro, con il velo nero al 70 % dietro.

| Widget | Misura della scheda |
| --- | --- |
| Meteo | 3 × 3 tile = **858 × 632**, con il dettaglio proprio |
| Luci, orario, musica | 3 × 2 tile = 858 × 413 |
| Data, temperatura, titolo | 2 × 2 tile = **564 × 413** |

Anche la scheda aperta è un numero intero di tile: niente misure a metà. Raggio 28, vetro scuro quasi opaco, X tonda da 48 in alto a sinistra, nome del widget a 28 e una riga che dice cosa fa a 22, 32 %.

L'apertura **parte dalla tile toccata**: il rettangolo della scheda va dalla tile alla misura piena al centro, in 240 ms con curva d'uscita, mentre il velo dietro sale dal 0 al 70 %. La posizione della tile la calcola la griglia (`rectPer`), così l'animazione non salta: se la tile è a sinistra, la scheda si allarga da sinistra.

La **sfocatura della scheda accende solo a scheda ferma**: durante l'apertura il vetro è solo traslucido (`senzaSfocatura`), e il filtro entra 260 ms dopo che l'animazione è finita (`Misure.pausaVetro`). Se la scheda si richiude o si interrompe, la sfocatura si spegne subito.

Ogni widget ha la **sua veste da aperto**: non è il pannello della griglia ingrandito. L'orario mostra l'ora a 200 con data, luogo e temperatura accanto; la musica ha la copertina grande a sinistra e brano, barra e comandi a destra; la data ha il numero a 150; la temperatura sta a 170; il titolo si legge a 64. Meteo e luci usano il loro dettaglio, che è già ricco.

### Dettaglio del meteo

In alto una scena di 210 px: **solo** un cielo a gradiente che cambia con la condizione, un bagliore largo e tenue in alto a destra (caldo col sereno, freddo con nuvole e pioggia) e un velo scuro in basso che serve al testo. Niente sole disegnato, niente nuvole a pallini, niente gocce o fulmini: era un disegno sopra il vetro e stonava. In basso a sinistra ci sono la temperatura (120), la condizione e il luogo con l'ora dell'aggiornamento.

Sotto, due file da tre riquadri, dal dettaglio più importante al meno: percepita, min/max, vento; umidità, pioggia, alba e tramonto. In fondo una riga dice da dove arrivano i dati: dal backend, oppure che sono dati di prova perché il backend non è collegato.

## 7. Modifica della griglia (pressione lunga)

Una pressione lunga su un punto vuoto della pagina Widget entra in modifica:
- ogni pannello mostra un contorno chiaro e il pulsante **⤢** in basso a destra;
- **trascinare** un pannello lo sposta: al rilascio si aggancia alla tile più vicina; se lì c'è un altro widget i due **si scambiano di posto**, come le icone di iOS. Se lo spazio per tutti non c'è, torna dov'era con uno scorrimento di 220 ms;
- durante il trascinamento si ridisegna solo il pannello in mano (lo spostamento sta in un `ValueNotifier`), gli altri restano fermi;
- il pulsante **⤢** fa il giro delle misure: 1×1 → 2×1 → 2×2 → 1×2 → 1×1. Se la misura non ci sta, il comando non applica niente;
- in basso il suggerimento con la pillola **Fine**, che esce dalla modifica.

La modifica vale solo per il tablet: quando il backend c'è, lo stesso risultato si salva in `config.json` e arriva dal telefono.

## Barre di sistema

Il tablet è in modalità immersiva: niente barra di stato (48 px in alto) e niente barra di navigazione. Se una barra compare per un errore del sistema, l'app rientra in immersiva entro 500 ms.

## Se il backend è spento

- Home: orologio e meteo mostrano gli ultimi dati al 40 %, riga "Backend non raggiungibile" in alto a destra, puntino luci grigio, comandi disattivati. **È lo stato di partenza oggi**: senza backend il tablet resta in questo stato e non dice mai di essere collegato.
- Griglia widget: widgets al 40 %, nessun comando attivo.
- Riconnessione ogni 5 s per 1 minuto, poi ogni 30 s. Nessun popup, nessuna schermata di errore.
